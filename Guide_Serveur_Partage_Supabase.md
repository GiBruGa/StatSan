# UrBizia — PlanSan : créer le serveur partagé (Supabase)

Ce guide t'emmène jusqu'à un serveur en ligne, gratuit, que je pourrai ensuite
brancher à PlanSan Mobile pour que tous les utilisateurs partagent les mêmes
constats terrain en temps réel.

---

## Étape 1 — Créer le compte et le projet

1. Va sur [supabase.com](https://supabase.com) → **Start your project**.
2. Inscris-toi (le plus simple : bouton « Continue with GitHub » si tu as un compte
   GitHub depuis PlanSan Mobile ; sinon email + mot de passe).
3. Clique **New project**.
4. Renseigne :
   - **Name** : `urbizia-plansan` (ou ce que tu veux, c'est juste un repère pour toi)
   - **Database Password** : génère-en un et **note-le quelque part en sécurité**
     (un gestionnaire de mots de passe, pas un post-it) — tu n'en auras normalement
     plus besoin après cette étape, mais il vaut mieux le garder.
   - **Region** : choisis une région européenne proche (`West EU (Paris)` si
     disponible, sinon `West EU (Ireland)` ou `Central EU (Frankfurt)`).
   - Plan : **Free** (sélectionné par défaut).
5. Clique **Create new project**. Compte environ 2 minutes de provisionnement.

---

## Étape 2 — Créer les tables

1. Une fois le projet prêt, dans le menu de gauche, clique **SQL Editor**.
2. Clique **New query**.
3. Ouvre le fichier `supabase_schema.sql` fourni à côté de ce guide, copie tout
   son contenu, colle-le dans l'éditeur.
4. Clique **Run** (ou Ctrl/Cmd + Entrée).
5. Un message de succès doit apparaître. Va dans **Table Editor** (menu de gauche)
   pour vérifier que les deux tables `toilette_annotations` et `new_points`
   existent bien, vides pour l'instant.

---

## Étape 2bis — Créer l'espace de stockage des photos

1. Dans le menu de gauche, clique **Storage**.
2. Clique **New bucket**.
3. Nom du bucket : `photos-terrain`.
4. Coche **Public bucket** (les photos seront accessibles par lien direct — cohérent
   avec le modèle de confiance déjà retenu pour la base de données ; voir la remarque
   de sécurité en introduction).
5. Clique **Create bucket**.

C'est tout — aucune configuration supplémentaire nécessaire, je m'occupe du reste
(l'upload automatique des photos vers ce bucket) une fois connecté au projet.

---

## Étape 2ter — Ajouter la table de la base toilettes (mise à jour ultérieure)

Cette étape vient s'ajouter après coup, pour permettre à PlanSan Mobile de récupérer
la base toilettes complète publiée depuis PlanSan desktop, sans attendre une nouvelle
version de l'app.

1. Dans **SQL Editor**, nouvelle requête.
2. Ouvre le fichier `supabase_schema_ajout_toilettes_base.sql`, copie tout son contenu.
3. Colle-le, clique **Run**.
4. Vérifie dans **Table Editor** qu'une nouvelle table `toilettes_base` est apparue.

Cette table reste vide tant que tu n'as pas cliqué une première fois sur **☁ Publier
la base toilettes** dans PlanSan desktop.

---

## Étape 3 — Récupérer les clés d'accès

1. Dans le menu de gauche, clique l'icône **⚙ Project Settings**, puis **API**.
2. Note (copie quelque part) ces deux valeurs :
   - **Project URL** — ressemble à `https://xxxxxxxxxxxx.supabase.co`
   - **anon public** (dans la section "Project API keys") — une longue chaîne de
     caractères commençant par `eyJ...`
3. **Ignore complètement** la clé `service_role` — celle-là est un secret complet
   qui donne un accès total à la base sans restriction, elle ne doit jamais être
   utilisée dans une application mobile ou un site public.

---

## Étape 4 — Me transmettre ces deux valeurs

Envoie-moi le **Project URL** et la clé **anon public** dans notre conversation.
Je m'en sers pour :

- Brancher PlanSan Mobile dessus (synchronisation automatique entre tous les
  téléphones utilisant l'app).
- Te régénérer une nouvelle version de l'app avec cette connexion intégrée.

---

## Ce que tu pourras faire ensuite, directement depuis Supabase

- **Voir les données en direct** : Table Editor → `toilette_annotations` ou
  `new_points` — chaque ligne représente un constat terrain, visible dès qu'un
  utilisateur synchronise depuis son téléphone.
- **Exporter en local** : sur chaque table, bouton **Export** (en haut à droite
  du Table Editor) → **Export table as CSV** — un fichier tableur téléchargé
  instantanément, sans repasser par moi.
- **Revenir en arrière si besoin** : si une ligne est corrompue ou en double, tu
  peux la modifier ou la supprimer directement dans le Table Editor, comme dans
  un tableur.

---

## Limites du plan gratuit (pour information, largement suffisant à ton échelle)

- **Base de données** : 500 Mo — les annotations texte (type, notation, notes) y
  occupent très peu de place ; largement suffisant pour des dizaines de milliers
  de constats.
- **Stockage des photos (bucket)** : 1 Go dédié, séparé de la base — à raison de
  150-200 Ko par photo compressée, cela représente environ 6 000 à 7 000 photos
  avant d'atteindre la limite gratuite.
- Le projet se met en pause automatiquement après 7 jours d'inactivité totale
  (aucune requête) — il suffit de rouvrir le dashboard Supabase pour le réactiver
  en quelques secondes, aucune donnée n'est perdue.
- Ces plafonds sont ceux du plan gratuit au moment de la rédaction de ce guide ;
  Supabase les ajuste de temps en temps — vérifiable sur leur page tarifs si un
  doute.
