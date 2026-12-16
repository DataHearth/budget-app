# budget-app

Appli de budget, en Flutter.

## Développement

L'environnement est fourni par un flake Nix (flake-parts + numtide/devshell),
chargé automatiquement par direnv :

```sh
direnv allow        # ou : nix develop
flutter pub get
flutter run
```

| Commande          | Rôle                                   |
| ----------------- | -------------------------------------- |
| `flutter analyze` | Analyse statique                       |
| `flutter test`    | Tests                                  |
| `nix fmt`         | Formatage (Nix et Dart, via treefmt)   |
