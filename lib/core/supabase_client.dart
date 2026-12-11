import 'package:supabase_flutter/supabase_flutter.dart';

/// Raccourci pour accéder au client Supabase partout dans l'app.
final supabase = Supabase.instance.client;

/// À appeler une seule fois, au tout début de main().
///
/// Récupère l'URL et la clé anon dans Supabase :
/// Project Settings -> API -> Project URL / anon public key
Future<void> initSupabase() async {
  await Supabase.initialize(
    url: 'https://fruewgugbnugatjaxvyb.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZydWV3Z3VnYm51Z2F0amF4dnliIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTAxNTU5NDUsImV4cCI6MjEwNTczMTk0NX0.6SOCRByIb63VhL4M6PNyJPjTdkk5aJC77N0uQ-_eo_8',
    // Flux « implicit » volontaire pour la réinitialisation de mot de passe :
    // le lien reçu par email contient directement les jetons (validés par
    // Supabase), au lieu d'un code PKCE dont le « verifier » n'existe que
    // dans le navigateur qui a demandé le lien. Sineon, ouvrir le lien dans
    // un autre navigateur (Chrome → Firefox) échoue à créer la session.
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.implicit,
    ),
  );
}