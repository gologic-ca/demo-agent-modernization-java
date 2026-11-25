# Agents de modernisation et enchaînement

Ce document décrit les agents spécialisés configurés dans [`.github/agents/`](../../.github/agents/) et le flux de modernisation coordonné par l’Orchestrator. Ce flux vise les mises à niveau de frameworks et de dépendances; il n’a pas pour objectif d’ajouter des fonctionnalités.

## Vue d’ensemble

```text
Orchestrator : prérequis, état du dépôt et branche
        |
        v
Discovery : état actuel et risques
        |
        v
Planner : plan ordonné et tâches délimitées
        |
        v
Orchestrator : phases et attribution des tâches
        |
        v
Coder : changements de modernisation
        |
        v
Verifier : contrôles et rapport
        | échec                 | succès
        v                       v
Coder corrige un problème    Dockerizer
        |                       |
        +--> Verifier           v
                            commit et résultats
```

Le flux exact dépend du plan produit et de la portée approuvée. Les agents ne se substituent pas les uns aux autres : chacun produit un livrable ou un résultat précis, puis transmet le relais à l’Orchestrator.

## Agents, rôles et responsabilités

### Orchestrator — coordination du flux

**Rôle :** pilote le processus de bout en bout; il ne planifie pas les changements techniques et n’écrit pas de code lui-même.

**Responsabilités :**
- Vérifier les outils et compétences nécessaires, ainsi que l’état Git (arbre de travail propre et branche synchronisée), puis créer une branche dédiée.
- Lancer Discovery puis Planner, en vérifiant la présence de leurs livrables avant de poursuivre.
- Transformer le plan en phases : tâches aux fichiers disjoints en parallèle, tâches qui touchent les mêmes fichiers en séquence; transmettre à chaque Coder un périmètre explicite.
- Attendre la fin de chaque phase et communiquer l’avancement.
- Lancer Verifier après les changements, puis organiser les corrections ciblées en cas d’échec.
- Après validation, lancer Dockerizer si la portée le prévoit, vérifier les artefacts attendus et finaliser le travail.

**Limite :** ne doit ni implémenter, ni inventer un plan ou des agents supplémentaires. Le périmètre d’orchestration est la modernisation approuvée.

### Discovery — évaluation de l’existant

**Rôle :** analyser la pile et son état actuel pour fournir une base factuelle à la planification.

**Responsabilités :**
- Inventorier langages, runtimes, frameworks, dépendances et versions.
- Évaluer CI/CD, configuration, observabilité, tests et risques, en vérifiant les versions auprès de la documentation ou de sources officielles.
- Exécuter les tests pour mesurer leur résultat, sans déduire leur couverture par simple inspection.
- Rédiger l’évaluation dans [`MODERNIZATION_ASSESSMENT.md`](MODERNIZATION_ASSESSMENT.md), avec les rubriques attendues par Planner.

**Livrable :** rapport d’évaluation uniquement. Discovery ne propose pas de plan d’exécution, ne modifie pas le code et ne lance pas d’autres agents.

### Planner — plan de modernisation

**Rôle :** transformer l’évaluation et la demande utilisateur en étapes de travail ordonnées et déléguables.

**Responsabilités :**
- Lire le rapport Discovery et tenir compte de la demande d’origine.
- Vérifier les versions cibles et noter les incertitudes, contraintes d’ordre et risques.
- Décomposer les changements en étapes à tâche unique, avec fichiers concernés et dépendances explicites. Le plan prescrit une mise à niveau Java isolée en premier lorsque celle-ci est requise.
- Produire [`MODERNIZATION_PLAN.md`](MODERNIZATION_PLAN.md) et créer un issue GitHub contenant le plan, en ajoutant l’issue au projet si pertinent.

**Limite :** Planner ne code pas et ne lance pas d’autres agents. Son plan sert d’entrée à l’Orchestrator, qui décide quelles tâches peuvent réellement s’exécuter en parallèle.

### Coder — réalisation des changements

**Rôle :** exécuter une tâche de modernisation définie par le plan ou une correction précisément extraite du rapport Verifier.

**Responsabilités :**
- Se limiter au périmètre et aux fichiers assignés; ne pas ajouter de fonctionnalités ni de changements non requis par la modernisation.
- Consulter la documentation actuelle des technologies concernées et suivre les conventions du projet.
- Pour les tâches Java, appliquer d’abord la compétence de gestion de version Java indiquée par ses instructions.
- Préserver le comportement existant et fournir des changements testables, en laissant les contrôles finaux à Verifier.

**Limite :** Coder ne pilote pas le flux et ne décide pas seul de la portée. Une correction après échec doit traiter le problème assigné, sans élargir le lot.

### Verifier — validation et rapport

**Rôle :** vérifier les changements et rapporter les résultats; il ne modifie jamais les fichiers.

**Responsabilités :**
- Confirmer que le JDK actif correspond à `.java-version`; arrêter les vérifications suivantes si ce n’est pas le cas.
- Construire le projet; si la compilation échoue, arrêter les contrôles dépendants.
- Exécuter les tests, vérifier les CVE des dépendances et examiner les régressions liées à la modernisation.
- Produire un rapport structuré dans [`VERIFICATION_REPORT.md`](VERIFICATION_REPORT.md), en distinguant les contrôles réussis, échoués ou ignorés et en indiquant les fichiers concernés et l’étendue de correction suggérée.

**Limite :** Verifier constate et rapporte; Coder corrige. L’Orchestrator décide de la reprise à partir du rapport.

### Dockerizer — conteneurisation

**Rôle :** créer ou moderniser les artefacts Docker après les autres changements, selon la portée retenue.

**Responsabilités :**
- Détecter la pile, les versions, les ports, la configuration et les dépendances externes.
- Concevoir une image de production multi-étape, un `.dockerignore` et, si demandé, une configuration Compose pour le développement.
- Éviter d’incorporer des secrets dans l’image; appliquer les pratiques de sécurité et de mise en cache adaptées.
- Construire et tester l’image lorsque l’environnement le permet, puis signaler les résultats et limites.

**Livrables typiques :** `Dockerfile`, `.dockerignore` et, si demandé, `docker-compose.yml`.

**Point de coordination :** les instructions de Dockerizer demandent un plan concis et la confirmation de l’utilisateur avant toute écriture. L’Orchestrator doit respecter cette étape de confirmation; si la conteneurisation n’est pas dans la portée approuvée, elle est omise.

## Enchaînement opérationnel

1. **Préparer le travail — Orchestrator.** Vérifier les prérequis, l’état du dépôt et la branche; interrompre le flux si les conditions exigées ne sont pas réunies.
2. **Établir le diagnostic — Discovery.** Analyser le projet et écrire l’évaluation. Sans ce livrable, le flux ne passe pas à la planification.
3. **Définir les étapes — Planner.** À partir de l’évaluation et de la demande, écrire un plan avec dépendances, fichiers et risques, puis créer l’issue GitHub exigée par ses instructions.
4. **Construire les phases — Orchestrator.** Respecter les dépendances du plan. Des tâches aux périmètres de fichiers distincts peuvent être parallélisées; si leurs fichiers se chevauchent, elles sont séquencées. Les changements de version Java que le plan marque comme isolés ne sont pas mélangés à d’autres mises à niveau.
5. **Appliquer le plan — Coder.** Réaliser les tâches assignées; l’Orchestrator attend que toute une phase soit terminée avant de lancer la suivante.
6. **Valider — Verifier.** Exécuter les contrôles dans l’ordre défini et écrire le rapport. Une erreur de JDK ou de compilation bloque les contrôles qui en dépendent.
7. **Corriger, si nécessaire — Coder puis Verifier.** L’Orchestrator choisit un problème actionnable du rapport, le transmet seul à Coder, puis relance Verifier. Le cycle se poursuit jusqu’à réussite ou blocage réel; les instructions de l’Orchestrator prévoient l’arrêt après trois tentatives consécutives infructueuses sur le même problème.
8. **Conteneuriser, si prévu — Dockerizer.** Après la validation réussie, produire et vérifier les artefacts demandés, avec la confirmation utilisateur requise par ses instructions.
9. **Finaliser — Orchestrator.** Vérifier les livrables, finaliser la branche (commit selon le flux orchestré) et communiquer les résultats.

## Livrables par étape

| Étape | Agent responsable | Livrable ou résultat |
|---|---|---|
| Diagnostic | Discovery | `docs/gologic/MODERNIZATION_ASSESSMENT.md` |
| Planification | Planner | `docs/gologic/MODERNIZATION_PLAN.md` et issue GitHub liée |
| Changements | Coder | Modifications limitées aux tâches attribuées |
| Validation | Verifier | Rapport de vérification; corrections déléguées à Coder en cas d’échec |
| Conteneurisation, si demandée | Dockerizer | `Dockerfile`, `.dockerignore`, `docker-compose.yml` si inclus dans la portée |
| Coordination et finalisation | Orchestrator | Phases ordonnées, contrôles des livrables et résultats finaux |
