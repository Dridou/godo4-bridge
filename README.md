# godo4-bridge

Skills Godot 4 pour Claude Code, faits pour un seul usage : le mien. Fork de [htdt/godogen](https://github.com/htdt/godogen), centré sur Godot 4 + GDScript.

## Contenu

- `skills/godot/` : les pièges Godot qui échouent sans erreur, la boucle de vérification en ligne de commande, et la capture d'images pour que Claude voie le jeu.
- `skills/asset-gen/` : génération d'assets. Images et sprites (GPT-Image, payant), 3D, personnages riggés et animés, sons et voix en local gratuit avec [godogen_assets](https://github.com/htdt/godogen_assets) (carte NVIDIA), Blender, et APIs payantes pour le reste.

Clés API (variables d'environnement, seulement pour la génération payante) : `OPENAI_API_KEY`, `XAI_API_KEY`, `GEMINI_API_KEY`, `TRIPO_API_KEY`.

## Installation (Windows)

Lier chaque dossier de skill dans les skills utilisateur de Claude Code (une jonction ne demande pas les droits admin) :

```bat
mkdir "%USERPROFILE%\.claude\skills"
mklink /J "%USERPROFILE%\.claude\skills\godot" "C:\chemin\vers\godo4-bridge\skills\godot"
mklink /J "%USERPROFILE%\.claude\skills\asset-gen" "C:\chemin\vers\godo4-bridge\skills\asset-gen"
```

Un `git pull` met ensuite le skill à jour partout.
