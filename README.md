# Ecommerce

Application Flutter de boutique en ligne avec catalogue, panier, authentification
et checkout.

## Prérequis

- Flutter et Dart compatibles avec les versions déclarées dans `pubspec.yaml`
- Une API joignable par l’application

## Configuration et lancement

Récupérez les dépendances puis fournissez l’URL de l’API au lancement :

```sh
flutter pub get
flutter run --dart-define=API_URL=https://votre-api.example
```

La connexion Google peut aussi recevoir un identifiant client via
`--dart-define=GOOGLE_CLIENT_ID=...`. La configuration OAuth native reste
nécessaire pour les plateformes concernées.

## Vérifications

```sh
flutter analyze
flutter test
```
