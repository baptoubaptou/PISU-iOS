# PISU — app iOS (SwiftUI)

Portage Swift de la maquette `output/maquettes/pisu-prototype.html` : consultation hors réseau des
protocoles MULOT niveaux 1, 2 et 3 (PDF originaux adulte/enfant), bilans, fiches techniques, pharmacologie,
calculettes de posologies, surface brûlée, chronomètre, calculatrice et cartes de révision.

## Lancer sur ton iPhone

1. Ouvre `PISUApp/PISU.xcodeproj` dans Xcode.
2. Sélectionne ta cible **PISU** puis ton iPhone dans la barre de schémas (ou *Product ▸ Destination*).
3. Dans l'onglet **Signing & Capabilities** de la cible, coche *Automatically manage signing*
   et choisis ton compte Apple (gratuit suffisant pour un test sur appareil personnel).
4. Branche l'iPhone en USB, fais confiance à l'ordinateur sur l'iPhone si demandé.
5. Appuie sur **▶ Run** (ou `Cmd+R`). L'app s'installe et se lance.

> Premier build : Xcode peut afficher « Verification » / provisioning — suis les invites sur l'iPhone
> (*Réglages ▸ Général ▸ VPN et gestion d'appareil ▸ Faire confiance*).

## Contenu embarqué (bundle)

- `Data/*.json` — index de la maquette (protocoles, bilans, fiches, références, calculettes)
- `PDFs/*.pdf` — 43 protocoles AMU/SSO adulte+enfant
- `PDFs/fiches/*.pdf` — 20 fiches techniques
- `PDFs/bilans/*.pdf` — 6 bilans

## Architecture

```
PISU/
├── PISUApp.swift          — @main, TabView (AMU / SSO / Bilans / Fiches / Plus), Router
├── Models.swift            — modèles Codable + cartes de révision
├── DataStore.swift         — chargement JSON + recherche globale
├── Theme.swift             — mode nuit, taille de texte, accessibilité
└── Views/
    ├── Components.swift    — visionneuse PDFKit, lignes, sélecteur Adulte/Enfant
    ├── DashboardView.swift — recherche globale, tuiles, favoris
    ├── ProtocolsTabView.swift — liste AMU/SSO + détail PDF + calculette de posologies
    ├── BilansTabView.swift — bilans XABCDE dépliables, bascule adulte/enfant
    ├── FichesTabView.swift — 20 fiches + PDF + restriction IADE
    ├── BurnToolView.swift  — surface brûlée (profils âge, zones, fractions ¼-½-¾, %SCB)
    ├── PlusView.swift      — révisions, références pharma/normes, favoris, réglages, à propos
    └── ToolsView.swift     — chronomètre/minuteur, calculatrice standard
```

## Régénérer le projet Xcode après ajout de fichiers

```bash
cd PISUApp && python3 gen_project.py
```

## Périmètre

Maquette fonctionnelle — **non destinée à la prise en charge**. Sources : trois MULOT niveaux 1, 2 et 3,
170 pages chacun, édition 2026 (validation 04/12/2025). Fonctionne entièrement hors réseau.

## Réalignement sur la maquette

- Navigation AMU / SSO / Bilans / Fiches / Plus, accueil par dashboard.
- Filtre Tout / Adultes / Enfant, cartes sans codes et sélection de la population avant ouverture.
- PDF original selon le niveau 1/2/3 choisi, renvois cliquables et loupe plein écran.
- Chrono en accordéon partagé entre protocole et calculette, témoin rouge pulsé quand il tourne replié.
- Suivi ACR adulte/enfant séparé : DSA numérotée, échecs, sections repliables, exsufflations et RACS/ECG.
- Sauvegarde locale des suivis, timestamps des chronos et saisies de calcul ; reprise au lancement.
- Calculs distincts par niveau et population, seuils âge/poids/SCB, plafonds et cumul déjà administré.
- Conversions : gouttes/min = mL/h × 20 / 60 ; gouttes/s = mL/h × 20 / 3600.
- Changer de niveau efface les saisies de calcul et ferme la calculette ; l’historique ACR est conservé.
- Crédits et accès au document complet dans À propos.

Les données médicales sont des transcriptions à valider, même si les tests logiciels passent.
Les règles nouvelles des niveaux 2/3 doivent être relues avec leurs branches du PDF ; aucune voie
absente de la source n’est déduite par le calculateur.

### Vérifications du moteur et de la reprise

Depuis la racine du projet :

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swiftc -module-cache-path /tmp/pisu-swift-test-cache PISUApp/PISU/Models.swift PISUApp/PISU/CalculationEngine.swift PISUApp/PISU/InterventionStore.swift PISUApp/Tests/CoreChecks.swift -o /tmp/pisu-core-checks
/tmp/pisu-core-checks PISUApp/PISU/Resources/Data
```

`python3 scripts/import_swift_levels.py` régénère les ressources natives à partir des trois PDF
conservés dans `output/maquettes/sources/`. Les règles communes sont copiées explicitement dans
chaque catalogue ; aucun repli d’un niveau absent vers le niveau 1 n’est effectué à l’exécution.

### Interface d’intervention

L’accueil contient la recherche, six favoris au maximum, leurs commandes de modification et quatre
outils : suivi ACR, calculatrice standard, surface brûlée, chrono. Les rubriques de la barre de
navigation ne sont pas dupliquées en tuiles. AMU réinitialise sa pile de navigation à chaque appui.
Les outils présentés conservent une barre de navigation commune ; Bilans/Fiches/Plus ont un retour
Accueil dans leur header. La pharmacologie est regroupée dans un sous-menu avec recherche.

Le thème est appliqué à chaque présentation native (y compris les fenêtres imbriquées). L’outil de
brûlure utilise des tracés vectoriels anatomiques continus, avec côtés D/G du patient et fractions
accessibles sous le dessin. Les pourcentages proviennent exclusivement de la table, pas du dessin.
Le dialogue DSA possède un compteur compact et deux grandes commandes de résultat.
Les calculettes ne proposent plus de concentration libre ; un volume n’est calculé que si la
préparation est chiffrée dans les données du protocole.

### Normes, échelles et révisions

« Plus » contient un sous-menu Normes et échelles avec recherche. Glasgow adulte et enfant,
Silverman, Malinas, APGAR et l’échelle des visages proposent les modes Interactif et Fiche texte.
Le bouton documentaire ouvre la page du PDF complet. Les cotations interactives sont construites
à partir des mêmes tableaux JSON que la fiche texte. Un total n’apparaît que si tous les critères
sont renseignés ; zéro est une cotation valide. APGAR conserve une saisie distincte pour chacun
des temps indiqués par la source. Le détail Y/V/M accompagne le Glasgow. Aucune classification
clinique ou thérapeutique supplémentaire n’est déduite du total.

`python3 scripts/import_score_artwork.py` extrait les illustrations originales des visages de la
page physique 150 du MULOT niveau 1. Les niveaux 2 et 3 ont la même page. Aucun visage de
remplacement n’est inventé. Les seuils et temps APGAR restent ceux du document et son
avertissement de validation est affiché dans le mode interactif.

Les révisions utilisent le pictogramme vectoriel système « brain » dans leur entrée et leur header.

## TestFlight

La version 1.0 (build 1) a été envoyée à App Store Connect et est « Prêt à tester » dans le groupe
interne « Testeurs PISU ». Application Apple : 6840113336 ; identifiant : com.pisu.app ; équipe SYNCOP.
L’archive et le récapitulatif de livraison sont dans `output/TestFlight/`.

Le projet contient le manifeste PrivacyInfo.xcprivacy, la déclaration du stockage local UserDefaults
(CA92.1) et le réglage SKIP_INSTALL=NO nécessaire à une archive d’application distribuable.
Pour une prochaine livraison, créer une nouvelle archive puis utiliser ExportOptions.plist avec
`xcodebuild -exportArchive -allowProvisioningUpdates`. La gestion du numéro de build est confiée
à Xcode à l’export. La distribution publique App Store n’a pas été demandée ni soumise.
