-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.profiles (
  id uuid NOT NULL,
  name text NOT NULL,
  email text NOT NULL,
  avatar_url text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT profiles_pkey PRIMARY KEY (id),
  CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id)
);
CREATE TABLE public.addresses (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  owner_id uuid NOT NULL,
  name text NOT NULL,
  description text,
  locality text,
  visibility USER-DEFINED NOT NULL DEFAULT 'PRIVATE'::visibility_enum,
  latitude double precision NOT NULL CHECK (latitude >= '-90'::integer::double precision AND latitude <= 90::double precision),
  longitude double precision NOT NULL CHECK (longitude >= '-180'::integer::double precision AND longitude <= 180::double precision),
  gps_type USER-DEFINED NOT NULL DEFAULT 'EXACT'::gps_type_enum,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  photo_url text,
  CONSTRAINT addresses_pkey PRIMARY KEY (id),
  CONSTRAINT addresses_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES public.profiles(id)
);
CREATE TABLE public.landmarks (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  address_id uuid NOT NULL,
  name text NOT NULL,
  description text,
  photo_url text,
  latitude double precision,
  longitude double precision,
  position_order integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT landmarks_pkey PRIMARY KEY (id),
  CONSTRAINT landmarks_address_id_fkey FOREIGN KEY (address_id) REFERENCES public.addresses(id)
);
CREATE TABLE public.route_steps (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  address_id uuid NOT NULL,
  step_order integer NOT NULL,
  instruction text NOT NULL,
  distance double precision,
  direction text,
  landmark_id uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT route_steps_pkey PRIMARY KEY (id),
  CONSTRAINT route_steps_address_id_fkey FOREIGN KEY (address_id) REFERENCES public.addresses(id),
  CONSTRAINT route_steps_landmark_id_fkey FOREIGN KEY (landmark_id) REFERENCES public.landmarks(id)
);
CREATE TABLE public.favorites (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL,
  address_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT favorites_pkey PRIMARY KEY (id),
  CONSTRAINT favorites_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id),
  CONSTRAINT favorites_address_id_fkey FOREIGN KEY (address_id) REFERENCES public.addresses(id)
);
CREATE TABLE public.address_permissions (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  address_id uuid NOT NULL,
  user_id uuid NOT NULL,
  permission USER-DEFINED NOT NULL DEFAULT 'VIEW'::permission_enum,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  revoked_at timestamp with time zone,
  CONSTRAINT address_permissions_pkey PRIMARY KEY (id),
  CONSTRAINT address_permissions_address_id_fkey FOREIGN KEY (address_id) REFERENCES public.addresses(id),
  CONSTRAINT address_permissions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);
CREATE TABLE public.share_links (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  address_id uuid NOT NULL,
  created_by uuid NOT NULL,
  token text NOT NULL DEFAULT encode(gen_random_bytes(16), 'hex'::text) UNIQUE,
  status USER-DEFINED NOT NULL DEFAULT 'ACTIVE'::link_status_enum,
  expires_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  revoked_at timestamp with time zone,
  max_uses integer CHECK (max_uses IS NULL OR max_uses > 0),
  CONSTRAINT share_links_pkey PRIMARY KEY (id),
  CONSTRAINT share_links_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id),
  CONSTRAINT share_links_address_id_fkey FOREIGN KEY (address_id) REFERENCES public.addresses(id)
);
CREATE TABLE public.share_link_uses (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  share_link_id uuid NOT NULL,
  used_by uuid,
  used_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT share_link_uses_pkey PRIMARY KEY (id),
  CONSTRAINT share_link_uses_share_link_id_fkey FOREIGN KEY (share_link_id) REFERENCES public.share_links(id),
  CONSTRAINT share_link_uses_used_by_fkey FOREIGN KEY (used_by) REFERENCES public.profiles(id)
);
CREATE TABLE public.share_link_redemptions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  share_link_id uuid NOT NULL,
  user_id uuid NOT NULL,
  redeemed_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT share_link_redemptions_pkey PRIMARY KEY (id),
  CONSTRAINT share_link_redemptions_share_link_id_fkey FOREIGN KEY (share_link_id) REFERENCES public.share_links(id),
  CONSTRAINT share_link_redemptions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id)
);