# Backend Prisma / MySQL

Ce dossier contient le modèle de données de la boutique. Il n'inclut pas encore
les routes HTTP : l'application Flutter a besoin d'une API REST à implémenter
pour ses appels `/auth`, `/products`, `/categories`, `/orders` et `/payments`.

## Tables

- `users` : comptes client/admin, connexion mot de passe ou Google.
- `addresses` : adresses enregistrées d'un compte.
- `categories` : catégories du catalogue.
- `products` et `product_images` : catalogue, prix, stock et images.
- `orders` et `order_items` : commande et copie des prix/noms au moment de l'achat.
- `payment_transactions` : suivi des paiements associés aux commandes.
- `reviews` : avis et notes produits.
- `refresh_tokens` : empreintes des jetons de renouvellement, jamais le jeton brut.

Les prix sont stockés en `Decimal` pour éviter les erreurs d'arrondi. Les
champs de livraison sont copiés dans chaque commande pour conserver l'adresse
utilisée même si le client modifie ensuite son carnet d'adresses. Le panier
Flutter actuel est local et n'a donc pas de table panier.

## Enums

- `UserRole` : `CUSTOMER`, `ADMIN`
- `ProductStatus` : `DRAFT`, `ACTIVE`, `ARCHIVED`
- `OrderStatus` : `PENDING`, `CONFIRMED`, `PROCESSING`, `SHIPPED`, `DELIVERED`, `CANCELLED`
- `PaymentMethod` : `MVOLA`, `ORANGE_MONEY`, `AIRTEL_MONEY`, `CASH_ON_DELIVERY`
- `PaymentStatus` : `PENDING`, `SUCCESS`, `FAILED`, `CANCELLED`
- `ReviewStatus` : `PENDING`, `PUBLISHED`, `REJECTED`

Les codes de paiement reçus par Flutter sont en minuscules (`mvola`,
`orange_money`, `airtel_money`, `cod`). L'API devra convertir ces codes vers
les valeurs Prisma correspondantes. Les montants renvoyés au client doivent
être sérialisés en nombres JSON.

## Démarrage local

Prérequis : Node.js 20+ et un serveur MySQL. Crée une base nommée `ecommerce`,
puis depuis ce dossier :

```sh
npm install
cp .env.example .env
```

Remplace les identifiants de `DATABASE_URL` dans `.env`, puis valide le schéma,
génère le client Prisma et crée les tables :

```sh
npm run db:validate
npm run db:generate
npm run db:migrate -- --name init
```

`npm run db:studio` ouvre Prisma Studio pour consulter les données.
Ne partage pas le fichier `.env` et utilise des identifiants propres à ton
environnement.
