# Snake 8086 🐍

Jeu Snake développé en assembleur 8086 pour DOS, dans le cadre du module **Architecture des Microprocesseurs** à l'ENSI.

## Fonctionnalités

- Déplacement du serpent avec les flèches directionnelles
- Nourriture aléatoire avec croissance du serpent
- Détection de collision (murs + soi-même)
- Score affiché en temps réel
- Écran Game Over avec score final

## Prérequis

- [NASM](https://www.nasm.us/) — assembleur
- [DOSBox-X](https://dosbox-x.com/) — émulateur DOS

## Compilation & Exécution

**1. Compiler (Windows cmd) :**
```bash
nasm -f bin snake_full.asm -o snake.com
```

**2. Lancer dans DOSBox-X :**
```
mount c C:\dos\snake
c:
snake.com
```

## Contrôles

| Touche | Action |
|--------|--------|
| `↑ ↓ ← →` | Déplacer le serpent |
| `ESC` | Quitter |

## Environnement technique

- Langage : Assembleur x86 (NASM, format `.com`)
- Mode graphique : INT 10h mode 13h (320×200, 256 couleurs)
- Entrée clavier : INT 16h
- Horloge : INT 1Ah (temporisation + aléatoire)
