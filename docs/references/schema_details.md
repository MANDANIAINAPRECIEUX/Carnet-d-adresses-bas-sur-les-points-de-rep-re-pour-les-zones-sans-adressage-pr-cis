# Détails du schéma Supabase (extraits de la base en ligne)

> Résultats des requêtes lancées dans l'éditeur SQL de Supabase le 11/12/2026. Ils complètent `schema.sql` (export du visualiseur).

## Contraintes

*(à coller : résultat de la requête sur `pg_constraint`)*

## Enums

*(à coller : résultat de la requête sur `pg_enum`)*

## RLS

*(à coller : résultat de la requête sur `pg_policies`)*

## Déclencheurs

*(à coller : résultat de la requête sur `pg_trigger`)*

## Fonctions

13 fonctions dans le schéma `public` (requête sur `pg_proc`).

### create_share_link

```sql
CREATE OR REPLACE FUNCTION public.create_share_link(p_address_id uuid, p_max_uses integer DEFAULT 1, p_duration_minutes integer DEFAULT 1440)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_link    public.share_links%rowtype;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'auth_required');
  END IF;

  IF p_duration_minutes IS NOT NULL
     AND (p_duration_minutes <= 0 OR p_duration_minutes > 525600) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_duration');
  END IF;

  IF p_max_uses IS NOT NULL AND p_max_uses <= 0 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_max_uses');
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.addresses
    WHERE id = p_address_id
      AND owner_id = v_user_id
  ) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  INSERT INTO public.share_links (
    address_id,
    created_by,
    status,
    expires_at,
    max_uses
  )
  VALUES (
    p_address_id,
    v_user_id,
    'ACTIVE',
    CASE
      WHEN p_duration_minutes IS NULL THEN NULL
      ELSE now() + make_interval(mins => p_duration_minutes)
    END,
    p_max_uses
  )
  RETURNING * INTO v_link;

  RETURN jsonb_build_object(
    'ok', true,
    'link', to_jsonb(v_link)
  );
END;
$function$
```

### get_address_by_token

```sql
CREATE OR REPLACE FUNCTION public.get_address_by_token(p_token text)
 RETURNS TABLE(address_id uuid, name text, description text, latitude double precision, longitude double precision, gps_type gps_type_enum)
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
begin
  -- Marque le lien comme EXPIRED si sa date est dépassée (auto-expiration RG20)
  update public.share_links
     set status = 'EXPIRED'
   where token = p_token
     and status = 'ACTIVE'
     and expires_at < now();

  return query
    select a.id, a.name, a.description, a.latitude, a.longitude, a.gps_type
    from public.share_links sl
    join public.addresses a on a.id = sl.address_id
    where sl.token = p_token
      and sl.status = 'ACTIVE'
      and sl.expires_at >= now();
end;
$function$
```

### get_my_shared_addresses

```sql
CREATE OR REPLACE FUNCTION public.get_my_shared_addresses()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  result    jsonb := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN result;
  END IF;

  SELECT jsonb_agg(
           jsonb_build_object(
             'token', sl.token,
             'expires_at', sl.expires_at,
             'address', jsonb_build_object(
               'id', a.id,
               'name', a.name,
               'locality', a.locality,
               'description', a.description,
               'latitude', a.latitude,
               'longitude', a.longitude,
               'gps_type', a.gps_type,
               'photo_url', a.photo_url,
               'visibility', a.visibility
             ),
             'shared_by', jsonb_build_object(
               'id', p.id,
               'name', p.name,
               'email', p.email
             ),
             'owner_name', p.name
           )
           ORDER BY slr.redeemed_at DESC
         )
    INTO result
  FROM public.share_link_redemptions slr
  JOIN public.share_links sl ON sl.id = slr.share_link_id
  JOIN public.addresses a    ON a.id  = sl.address_id
  LEFT JOIN public.profiles p ON p.id = sl.created_by
  WHERE slr.user_id = v_user_id
    AND sl.created_by != v_user_id
    AND sl.status = 'ACTIVE'
    AND sl.revoked_at IS NULL
    AND (sl.expires_at IS NULL OR sl.expires_at > now());

  RETURN COALESCE(result, '[]'::jsonb);
END;
$function$
```

### get_shared_address_by_link

```sql
CREATE OR REPLACE FUNCTION public.get_shared_address_by_link(p_share_link_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_address_id uuid;
  v_expires_at timestamptz;
  v_shared_by  text;
begin
  if auth.uid() is null then
    raise exception 'Authentification requise.';
  end if;

  -- Deux conditions : le destinataire a déjà ouvert ce lien (journal) ET le
  -- lien est toujours valide. Une révocation ou une expiration coupe l'accès.
  select sl.address_id, sl.expires_at, p.name
    into v_address_id, v_expires_at, v_shared_by
  from public.share_links sl
  left join public.profiles p on p.id = sl.created_by
  where sl.id = p_share_link_id
    and sl.status = 'ACTIVE'
    and sl.expires_at > now()
    and exists (
      select 1
      from public.share_link_uses u
      where u.share_link_id = sl.id
        and u.used_by = auth.uid()
    );

  if v_address_id is null then
    return null;
  end if;

  return (
    select jsonb_build_object(
      'address', to_jsonb(a),
      'landmarks', coalesce(
        (select jsonb_agg(to_jsonb(l) order by l.position_order)
           from public.landmarks l
          where l.address_id = a.id),
        '[]'::jsonb
      ),
      'steps', coalesce(
        (select jsonb_agg(to_jsonb(s) order by s.step_order)
           from public.route_steps s
          where s.address_id = a.id),
        '[]'::jsonb
      ),
      'expires_at', v_expires_at,
      'shared_by', v_shared_by
    )
    from public.addresses a
    where a.id = v_address_id
  );
end;
$function$
```

### get_shared_address_full

```sql
CREATE OR REPLACE FUNCTION public.get_shared_address_full(p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id    uuid := auth.uid();
  v_link       public.share_links%rowtype;
  v_addr       public.addresses%rowtype;
  v_landmarks  jsonb := '[]'::jsonb;
  v_steps      jsonb := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise pour consulter un lien partagé.';
  END IF;

  SELECT *
    INTO v_link
  FROM public.share_links
  WHERE token = p_token
    AND status = 'ACTIVE'
    AND expires_at > now()
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  SELECT *
    INTO v_addr
  FROM public.addresses
  WHERE id = v_link.address_id;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  SELECT COALESCE(jsonb_agg(to_jsonb(l) ORDER BY l.position_order, l.created_at), '[]'::jsonb)
    INTO v_landmarks
  FROM public.landmarks l
  WHERE l.address_id = v_addr.id;

  SELECT COALESCE(jsonb_agg(to_jsonb(s) ORDER BY s.step_order), '[]'::jsonb)
    INTO v_steps
  FROM public.route_steps s
  WHERE s.address_id = v_addr.id;

  RETURN jsonb_build_object(
    'address',    to_jsonb(v_addr),
    'landmarks',  v_landmarks,
    'steps',      v_steps
  );
END;
$function$
```

### handle_new_user

```sql
CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
begin
  insert into public.profiles (id, name, email)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)), new.email);
  return new;
end;
$function$
```

### has_address_access

```sql
CREATE OR REPLACE FUNCTION public.has_address_access(addr_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists (
    select 1 from public.addresses a
    where a.id = addr_id
      and (
        a.visibility = 'PUBLIC'
        or a.owner_id = auth.uid()
        or public.has_permission(a.id)
      )
  );
$function$
```

### has_permission

```sql
CREATE OR REPLACE FUNCTION public.has_permission(addr_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists (
    select 1 from public.address_permissions p
    where p.address_id = addr_id
      and p.user_id = auth.uid()
      and p.revoked_at is null
  );
$function$
```

### is_owner

```sql
CREATE OR REPLACE FUNCTION public.is_owner(addr_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists (
    select 1 from public.addresses a
    where a.id = addr_id and a.owner_id = auth.uid()
  );
$function$
```

### record_share_open

```sql
CREATE OR REPLACE FUNCTION public.record_share_open(p_token text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_link_id uuid;
  v_user_id uuid := auth.uid();
  v_created_by uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT id, created_by
    INTO v_link_id, v_created_by
  FROM public.share_links
  WHERE token = p_token
    AND status = 'ACTIVE'
    AND expires_at > now()
  FOR UPDATE;

  IF v_link_id IS NULL THEN
    RETURN;
  END IF;

  -- Ne pas enregistrer si le propriétaire ouvre son propre lien
  IF v_created_by = v_user_id THEN
    RETURN;
  END IF;

  INSERT INTO public.share_link_uses (share_link_id, used_by)
  VALUES (v_link_id, v_user_id)
  ON CONFLICT (share_link_id, used_by) DO NOTHING;
END;
$function$
```

### redeem_share_link

```sql
CREATE OR REPLACE FUNCTION public.redeem_share_link(p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id       uuid := auth.uid();
  v_link          public.share_links%rowtype;
  v_addr          public.addresses%rowtype;
  v_landmarks     jsonb := '[]'::jsonb;
  v_steps         jsonb := '[]'::jsonb;
  v_used_count    integer := 0;
  v_already       boolean := false;
  v_is_owner      boolean := false;
  v_remaining     integer;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'auth_required');
  END IF;

  IF p_token IS NULL OR btrim(p_token) = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  -- Le verrou sérialise les demandes concurrentes sur le même lien : deux
  -- personnes ne peuvent pas consommer la dernière place en même temps.
  SELECT *
    INTO v_link
  FROM public.share_links
  WHERE token = p_token
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  IF v_link.status = 'REVOKED' OR v_link.revoked_at IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'revoked');
  END IF;

  IF v_link.status = 'EXPIRED' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'expired');
  END IF;

  IF v_link.status <> 'ACTIVE' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  IF v_link.expires_at IS NOT NULL AND v_link.expires_at <= now() THEN
    RETURN jsonb_build_object('ok', false, 'error', 'expired');
  END IF;

  v_is_owner := v_link.created_by = v_user_id;

  SELECT count(*)
    INTO v_used_count
  FROM public.share_link_redemptions
  WHERE share_link_id = v_link.id;

  SELECT EXISTS (
    SELECT 1
    FROM public.share_link_redemptions
    WHERE share_link_id = v_link.id
      AND user_id = v_user_id
  )
    INTO v_already;

  -- Un compte déjà enregistré peut rouvrir le lien sans consommer de place.
  -- Le propriétaire peut toujours consulter son propre lien.
  IF NOT v_is_owner AND NOT v_already THEN
    IF v_link.max_uses IS NOT NULL
       AND v_used_count >= v_link.max_uses THEN
      RETURN jsonb_build_object('ok', false, 'error', 'full');
    END IF;

    INSERT INTO public.share_link_redemptions (share_link_id, user_id)
    VALUES (v_link.id, v_user_id)
    ON CONFLICT (share_link_id, user_id) DO NOTHING;

    -- Compatibilité avec « Partagées avec moi » et les notifications.
    INSERT INTO public.share_link_uses (share_link_id, used_by)
    VALUES (v_link.id, v_user_id)
    ON CONFLICT (share_link_id, used_by) DO NOTHING;

    v_used_count := v_used_count + 1;
  END IF;

  SELECT *
    INTO v_addr
  FROM public.addresses
  WHERE id = v_link.address_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  SELECT COALESCE(
           jsonb_agg(
             jsonb_build_object(
               'id', l.id,
               'address_id', l.address_id,
               'name', l.name,
               'description', l.description,
               'photo_url', l.photo_url,
               'latitude', l.latitude,
               'longitude', l.longitude,
               'position_order', l.position_order
             )
             ORDER BY l.position_order, l.created_at
           ),
           '[]'::jsonb
         )
    INTO v_landmarks
  FROM public.landmarks l
  WHERE l.address_id = v_addr.id;

  SELECT COALESCE(
           jsonb_agg(
             jsonb_build_object(
               'id', s.id,
               'address_id', s.address_id,
               'step_order', s.step_order,
               'instruction', s.instruction,
               'distance', s.distance,
               'direction', s.direction,
               'landmark_id', s.landmark_id
             )
             ORDER BY s.step_order
           ),
           '[]'::jsonb
         )
    INTO v_steps
  FROM public.route_steps s
  WHERE s.address_id = v_addr.id;

  v_remaining := CASE
    WHEN v_link.max_uses IS NULL THEN NULL
    ELSE greatest(v_link.max_uses - v_used_count, 0)
  END;

  RETURN jsonb_build_object(
    'ok', true,
    'address', jsonb_build_object(
      'id', v_addr.id,
      'name', v_addr.name,
      'description', v_addr.description,
      'locality', v_addr.locality,
      'latitude', v_addr.latitude,
      'longitude', v_addr.longitude,
      'gps_type', v_addr.gps_type,
      'photo_url', v_addr.photo_url,
      'visibility', v_addr.visibility,
      'created_at', v_addr.created_at
    ),
    'landmarks', v_landmarks,
    'steps', v_steps,
    'expires_at', v_link.expires_at,
    'max_uses', v_link.max_uses,
    'used_count', v_used_count,
    'remaining', v_remaining,
    'already_redeemed', v_already,
    'is_owner', v_is_owner
  );
END;
$function$
```

### revoke_share_link

```sql
CREATE OR REPLACE FUNCTION public.revoke_share_link(p_link_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_id      uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'auth_required');
  END IF;

  UPDATE public.share_links
  SET status = 'REVOKED',
      revoked_at = COALESCE(revoked_at, now())
  WHERE id = p_link_id
    AND created_by = v_user_id
  RETURNING id INTO v_id;

  IF v_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  RETURN jsonb_build_object('ok', true);
END;
$function$
```

### rls_auto_enable

```sql
CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$
```

## Droits

Droit d'exécution des fonctions pour les rôles `anon` (non connecté) et `authenticated` (connecté), d'après `has_function_privilege`.

| Fonction | anon | authenticated |
|---|---|---|
| create_share_link | oui | oui |
| get_address_by_token | oui | oui |
| get_my_shared_addresses | oui | oui |
| get_shared_address_by_link | non | oui |
| get_shared_address_full | non | non |
| handle_new_user | oui | oui |
| has_address_access | oui | oui |
| has_permission | oui | oui |
| is_owner | oui | oui |
| record_share_open | non | non |
| redeem_share_link | oui | oui |
| revoke_share_link | oui | oui |
| rls_auto_enable | oui | oui |

[
  {
    "table_name": "profiles",
    "conname": "profiles_id_fkey",
    "definition": "FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE"
  },
  {
    "table_name": "profiles",
    "conname": "profiles_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "addresses",
    "conname": "addresses_latitude_check",
    "definition": "CHECK (((latitude >= ('-90'::integer)::double precision) AND (latitude <= (90)::double precision)))"
  },
  {
    "table_name": "addresses",
    "conname": "addresses_longitude_check",
    "definition": "CHECK (((longitude >= ('-180'::integer)::double precision) AND (longitude <= (180)::double precision)))"
  },
  {
    "table_name": "addresses",
    "conname": "addresses_owner_id_fkey",
    "definition": "FOREIGN KEY (owner_id) REFERENCES profiles(id) ON DELETE CASCADE"
  },
  {
    "table_name": "addresses",
    "conname": "addresses_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "landmarks",
    "conname": "landmarks_address_id_fkey",
    "definition": "FOREIGN KEY (address_id) REFERENCES addresses(id) ON DELETE CASCADE"
  },
  {
    "table_name": "landmarks",
    "conname": "landmarks_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "route_steps",
    "conname": "route_steps_address_id_fkey",
    "definition": "FOREIGN KEY (address_id) REFERENCES addresses(id) ON DELETE CASCADE"
  },
  {
    "table_name": "route_steps",
    "conname": "route_steps_address_id_step_order_key",
    "definition": "UNIQUE (address_id, step_order)"
  },
  {
    "table_name": "route_steps",
    "conname": "route_steps_landmark_id_fkey",
    "definition": "FOREIGN KEY (landmark_id) REFERENCES landmarks(id) ON DELETE SET NULL"
  },
  {
    "table_name": "route_steps",
    "conname": "route_steps_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "favorites",
    "conname": "favorites_address_id_fkey",
    "definition": "FOREIGN KEY (address_id) REFERENCES addresses(id) ON DELETE CASCADE"
  },
  {
    "table_name": "favorites",
    "conname": "favorites_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "favorites",
    "conname": "favorites_user_id_address_id_key",
    "definition": "UNIQUE (user_id, address_id)"
  },
  {
    "table_name": "favorites",
    "conname": "favorites_user_id_fkey",
    "definition": "FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE"
  },
  {
    "table_name": "address_permissions",
    "conname": "address_permissions_address_id_fkey",
    "definition": "FOREIGN KEY (address_id) REFERENCES addresses(id) ON DELETE CASCADE"
  },
  {
    "table_name": "address_permissions",
    "conname": "address_permissions_address_id_user_id_key",
    "definition": "UNIQUE (address_id, user_id)"
  },
  {
    "table_name": "address_permissions",
    "conname": "address_permissions_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "address_permissions",
    "conname": "address_permissions_user_id_fkey",
    "definition": "FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE"
  },
  {
    "table_name": "share_links",
    "conname": "share_links_address_id_fkey",
    "definition": "FOREIGN KEY (address_id) REFERENCES addresses(id) ON DELETE CASCADE"
  },
  {
    "table_name": "share_links",
    "conname": "share_links_created_by_fkey",
    "definition": "FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE CASCADE"
  },
  {
    "table_name": "share_links",
    "conname": "share_links_max_uses_check",
    "definition": "CHECK (((max_uses IS NULL) OR (max_uses > 0)))"
  },
  {
    "table_name": "share_links",
    "conname": "share_links_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "share_links",
    "conname": "share_links_token_key",
    "definition": "UNIQUE (token)"
  },
  {
    "table_name": "share_link_uses",
    "conname": "share_link_uses_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "share_link_uses",
    "conname": "share_link_uses_share_link_id_fkey",
    "definition": "FOREIGN KEY (share_link_id) REFERENCES share_links(id) ON DELETE CASCADE"
  },
  {
    "table_name": "share_link_uses",
    "conname": "share_link_uses_used_by_fkey",
    "definition": "FOREIGN KEY (used_by) REFERENCES profiles(id) ON DELETE SET NULL"
  },
  {
    "table_name": "share_link_redemptions",
    "conname": "share_link_redemptions_pkey",
    "definition": "PRIMARY KEY (id)"
  },
  {
    "table_name": "share_link_redemptions",
    "conname": "share_link_redemptions_share_link_id_fkey",
    "definition": "FOREIGN KEY (share_link_id) REFERENCES share_links(id) ON DELETE CASCADE"
  },
  {
    "table_name": "share_link_redemptions",
    "conname": "share_link_redemptions_share_link_id_user_id_key",
    "definition": "UNIQUE (share_link_id, user_id)"
  },
  {
    "table_name": "share_link_redemptions",
    "conname": "share_link_redemptions_user_id_fkey",
    "definition": "FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE"
  }
]

[
  {
    "typname": "gps_type_enum",
    "valeurs": "EXACT, ACCESS_POINT"
  },
  {
    "typname": "link_status_enum",
    "valeurs": "ACTIVE, EXPIRED, REVOKED"
  },
  {
    "typname": "permission_enum",
    "valeurs": "VIEW"
  },
  {
    "typname": "visibility_enum",
    "valeurs": "PUBLIC, PRIVATE"
  }
]

[
  {
    "tablename": "address_permissions",
    "policyname": "permissions_select",
    "cmd": "SELECT",
    "roles": "{public}",
    "qual": "((user_id = auth.uid()) OR is_owner(address_id))",
    "with_check": null
  },
  {
    "tablename": "address_permissions",
    "policyname": "permissions_write_owner",
    "cmd": "ALL",
    "roles": "{public}",
    "qual": "is_owner(address_id)",
    "with_check": "is_owner(address_id)"
  },
  {
    "tablename": "addresses",
    "policyname": "addresses_delete_own",
    "cmd": "DELETE",
    "roles": "{public}",
    "qual": "(owner_id = auth.uid())",
    "with_check": null
  },
  {
    "tablename": "addresses",
    "policyname": "addresses_insert_own",
    "cmd": "INSERT",
    "roles": "{public}",
    "qual": null,
    "with_check": "(owner_id = auth.uid())"
  },
  {
    "tablename": "addresses",
    "policyname": "addresses_select",
    "cmd": "SELECT",
    "roles": "{public}",
    "qual": "((owner_id = auth.uid()) OR has_address_access(id))",
    "with_check": null
  },
  {
    "tablename": "addresses",
    "policyname": "addresses_update_own",
    "cmd": "UPDATE",
    "roles": "{public}",
    "qual": "(owner_id = auth.uid())",
    "with_check": null
  },
  {
    "tablename": "favorites",
    "policyname": "favorites_delete_own",
    "cmd": "DELETE",
    "roles": "{public}",
    "qual": "(user_id = auth.uid())",
    "with_check": null
  },
  {
    "tablename": "favorites",
    "policyname": "favorites_insert_own",
    "cmd": "INSERT",
    "roles": "{public}",
    "qual": null,
    "with_check": "((user_id = auth.uid()) AND has_address_access(address_id))"
  },
  {
    "tablename": "favorites",
    "policyname": "favorites_select_own",
    "cmd": "SELECT",
    "roles": "{public}",
    "qual": "(user_id = auth.uid())",
    "with_check": null
  },
  {
    "tablename": "landmarks",
    "policyname": "landmarks_select",
    "cmd": "SELECT",
    "roles": "{public}",
    "qual": "has_address_access(address_id)",
    "with_check": null
  },
  {
    "tablename": "landmarks",
    "policyname": "landmarks_write_owner",
    "cmd": "ALL",
    "roles": "{public}",
    "qual": "is_owner(address_id)",
    "with_check": "is_owner(address_id)"
  },
  {
    "tablename": "profiles",
    "policyname": "profiles_select_authenticated",
    "cmd": "SELECT",
    "roles": "{public}",
    "qual": "(auth.role() = 'authenticated'::text)",
    "with_check": null
  },
  {
    "tablename": "profiles",
    "policyname": "profiles_update_own",
    "cmd": "UPDATE",
    "roles": "{public}",
    "qual": "(id = auth.uid())",
    "with_check": null
  },
  {
    "tablename": "route_steps",
    "policyname": "steps_select",
    "cmd": "SELECT",
    "roles": "{public}",
    "qual": "has_address_access(address_id)",
    "with_check": null
  },
  {
    "tablename": "route_steps",
    "policyname": "steps_write_owner",
    "cmd": "ALL",
    "roles": "{public}",
    "qual": "is_owner(address_id)",
    "with_check": "is_owner(address_id)"
  },
  {
    "tablename": "share_link_redemptions",
    "policyname": "share_link_redemptions_select_owner",
    "cmd": "SELECT",
    "roles": "{authenticated}",
    "qual": "((user_id = auth.uid()) OR (EXISTS ( SELECT 1\n   FROM share_links sl\n  WHERE ((sl.id = share_link_redemptions.share_link_id) AND (sl.created_by = auth.uid())))))",
    "with_check": null
  },
  {
    "tablename": "share_link_uses",
    "policyname": "share_link_uses_select_own",
    "cmd": "SELECT",
    "roles": "{authenticated}",
    "qual": "(used_by = auth.uid())",
    "with_check": null
  },
  {
    "tablename": "share_link_uses",
    "policyname": "share_link_uses_select_owner",
    "cmd": "SELECT",
    "roles": "{authenticated}",
    "qual": "(EXISTS ( SELECT 1\n   FROM share_links sl\n  WHERE ((sl.id = share_link_uses.share_link_id) AND (sl.created_by = auth.uid()))))",
    "with_check": null
  },
  {
    "tablename": "share_links",
    "policyname": "share_links_owner_all",
    "cmd": "ALL",
    "roles": "{public}",
    "qual": "(created_by = auth.uid())",
    "with_check": "((created_by = auth.uid()) AND is_owner(address_id))"
  }
]

[
  {
    "table_name": "auth.users",
    "tgname": "on_auth_user_created",
    "definition": "CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user()"
  }
]