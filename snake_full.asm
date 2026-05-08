; ============================================================
; snake_full.asm - Jeu Snake complet en assembleur 8086
; ENSI - Module Architecture des Microprocesseurs
;
; Compilation : nasm -f bin snake_full.asm -o snake_full.com
; Execution   : snake_full.com  (dans DOSBox)
;
; Fonctionnalites :
;   - Deplacement du serpent (4 fleches)
;   - Nourriture (rouge) + croissance
;   - Collision murs + collision soi-meme
;   - Score (barre blanche en haut de l'ecran)
;   - Ecran Game Over en mode texte avec score final numerique
; ============================================================

org 100h
jmp start

; ============================================================
;  DONNEES
; ============================================================

; Grille de jeu : 80 colonnes (0-79) x 50 lignes (0-49)
; Chaque cellule = 4x4 pixels => 80*4=320px, 50*4=200px

snake_x   times 100 db 0   ; coordonnees X de chaque segment
snake_y   times 100 db 0   ; coordonnees Y de chaque segment
snake_len db 4             ; longueur courante
dir       db 1             ; 1=droite 2=gauche 3=haut 4=bas

food_x    db 20
food_y    db 10

score     dw 0

msg_go    db 13,10
          db '================================',13,10
          db '          GAME  OVER            ',13,10
          db '================================',13,10,'$'

msg_sc    db 13,10,'          SCORE : $'

msg_end   db 13,10,13,10
          db '  Appuyez sur une touche...     ',13,10,'$'

; ============================================================
;  INITIALISATION
; ============================================================
start:
    mov ax, 0013h       ; Mode graphique 320x200x256
    int 10h

    ; Serpent initial : tete en (40,12), corps vers la gauche
    mov byte [snake_x+0], 40
    mov byte [snake_x+1], 39
    mov byte [snake_x+2], 38
    mov byte [snake_x+3], 37
    mov byte [snake_y+0], 12
    mov byte [snake_y+1], 12
    mov byte [snake_y+2], 12
    mov byte [snake_y+3], 12

    call place_food

; ============================================================
;  BOUCLE PRINCIPALE
; ============================================================
main_loop:
    call input
    call update
    call draw
    call delay
    jmp  main_loop

; ============================================================
;  ENTREE CLAVIER
; ============================================================
input:
    mov ah, 01h
    int 16h
    jz  input_done

    mov ah, 00h
    int 16h

    cmp al, 1Bh
    je  quit_now

    cmp ah, 4Dh
    je  go_right
    cmp ah, 4Bh
    je  go_left
    cmp ah, 48h
    je  go_up
    cmp ah, 50h
    je  go_down

input_done:
    ret

quit_now:
    mov ax, 4C00h
    int 21h

go_right:
    cmp byte [dir], 2
    je  input_done
    mov byte [dir], 1
    ret

go_left:
    cmp byte [dir], 1
    je  input_done
    mov byte [dir], 2
    ret

go_up:
    cmp byte [dir], 4
    je  input_done
    mov byte [dir], 3
    ret

go_down:
    cmp byte [dir], 3
    je  input_done
    mov byte [dir], 4
    ret

; ============================================================
;  MISE A JOUR
; ============================================================
update:
    ; 1. Decaler le corps (queue -> tete)
    movzx cx, byte [snake_len]
    dec   cx
    jz    update_head

    mov si, cx
shift_body:
    mov di, si
    dec di
    mov al, [snake_x + di]
    mov [snake_x + si], al
    mov al, [snake_y + di]
    mov [snake_y + si], al
    dec si
    jnz shift_body

    ; 2. Deplacer la tete
update_head:
    mov al, [dir]
    cmp al, 1
    je  do_right
    cmp al, 2
    je  do_left
    cmp al, 3
    je  do_up
    inc byte [snake_y]   ; dir == 4 -> bas
    jmp check_walls

do_right:
    inc byte [snake_x]
    jmp check_walls
do_left:
    dec byte [snake_x]
    jmp check_walls
do_up:
    dec byte [snake_y]

    ; 3. Collision murs
check_walls:
    ; x doit etre dans [1..78] (on laisse 1 cellule de bord)
    mov al, [snake_x]
    cmp al, 79
    jae do_game_over
    cmp al, 0
    je  do_game_over

    ; y doit etre dans [1..48]
    mov al, [snake_y]
    cmp al, 49
    jae do_game_over
    cmp al, 0
    je  do_game_over

    ; 4. Collision soi-meme
    movzx cx, byte [snake_len]
    dec   cx
    jz    check_food

    mov si, 1
check_self_loop:
    mov al, [snake_x]
    cmp al, [snake_x + si]
    jne check_self_next
    mov al, [snake_y]
    cmp al, [snake_y + si]
    je  do_game_over
check_self_next:
    inc si
    dec cx
    jnz check_self_loop

    ; 5. Manger la nourriture
check_food:
    mov al, [snake_x]
    cmp al, [food_x]
    jne update_done
    mov al, [snake_y]
    cmp al, [food_y]
    jne update_done

    ; Grandir
    mov al, [snake_len]
    cmp al, 99
    jae skip_grow
    inc byte [snake_len]
skip_grow:
    add word [score], 10
    call place_food

update_done:
    ret

do_game_over:
    call game_over_screen  ; ne revient pas

; ============================================================
;  PLACEMENT NOURRITURE (pseudo-aleatoire via ticks BIOS)
; ============================================================
place_food:
    push ax
    push bx
    push cx
    push dx

    mov ah, 00h
    int 1Ah             ; CX:DX = ticks depuis minuit

    ; food_x = (DX mod 77) + 1  => 1..77
    mov ax, dx
    xor dx, dx
    mov bx, 77
    div bx
    inc dl
    mov [food_x], dl

    ; food_y = (CX mod 47) + 1  => 1..47
    mov ax, cx
    xor dx, dx
    mov bx, 47
    div bx
    inc dl
    mov [food_y], dl

    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ============================================================
;  DESSIN
; ============================================================
draw:
    mov ax, 0A000h
    mov es, ax

    ; --- Effacer l'ecran (bleu fonce = couleur 1) ---
    xor di, di
    mov cx, 64000
    mov al, 1
    rep stosb

    ; --- Serpent (blocs 4x4 pixels) ---
    movzx cx, byte [snake_len]
    xor si, si

draw_snake:
    push cx
    push si

    ; offset pixel = (snake_y[si] * 4) * 320 + snake_x[si] * 4
    movzx ax, byte [snake_y + si]
    shl   ax, 2             ; y * 4
    mov   bx, 320
    mul   bx                ; ax = y_pix * 320

    movzx bx, byte [snake_x + si]
    shl   bx, 2             ; x_pix
    add   ax, bx
    mov   di, ax

    ; Couleur : tete=jaune(14), corps=vert(10)
    mov al, 10
    cmp si, 0
    jne draw_block
    mov al, 14

draw_block:
    push cx
    mov  cx, 4              ; 4 lignes
draw_row_loop:
    push di
    push ax
    stosb
    stosb
    stosb
    stosb
    pop  ax
    pop  di
    add  di, 320
    loop draw_row_loop
    pop  cx

    pop  si
    pop  cx
    inc  si
    dec  cx
    jnz  draw_snake

    ; --- Nourriture (rouge=12, bloc 4x4) ---
    movzx ax, byte [food_y]
    shl   ax, 2
    mov   bx, 320
    mul   bx
    movzx bx, byte [food_x]
    shl   bx, 2
    add   ax, bx
    mov   di, ax

    mov al, 12
    mov cx, 4
draw_food:
    push di
    push ax
    stosb
    stosb
    stosb
    stosb
    pop  ax
    pop  di
    add  di, 320
    loop draw_food

    ; --- Barre de score (pixels blancs, ligne y=0) ---
    ; 1 pixel par 10 points, max 319
    mov  ax, [score]
    xor  dx, dx
    mov  bx, 10
    div  bx
    cmp  ax, 319
    jbe  draw_score
    mov  ax, 319
draw_score:
    mov  cx, ax
    jcxz draw_done
    mov  di, 0
    mov  al, 15
    rep  stosb

draw_done:
    ret

; ============================================================
;  TEMPORISATION (~2 ticks BIOS = ~110ms)
; ============================================================
delay:
    push ax
    push bx
    push dx

    mov ah, 00h
    int 1Ah
    mov bx, dx          ; tick de depart

delay_loop:
    mov ah, 00h
    int 1Ah
    sub dx, bx
    cmp dx, 2
    jb  delay_loop

    pop dx
    pop bx
    pop ax
    ret

; ============================================================
;  ECRAN GAME OVER
; ============================================================
game_over_screen:
    ; Mode texte 80x25
    mov ax, 0003h
    int 10h

    mov ah, 09h
    mov dx, msg_go
    int 21h

    mov ah, 09h
    mov dx, msg_sc
    int 21h

    ; Afficher score numerique
    mov ax, [score]
    call print_word

    mov ah, 09h
    mov dx, msg_end
    int 21h

    ; Attendre touche
    mov ah, 00h
    int 16h

    mov ax, 4C00h
    int 21h

; ============================================================
;  PRINT_WORD : affiche AX en decimal (INT 21h AH=02h)
; ============================================================
print_word:
    push ax
    push bx
    push cx
    push dx

    mov  bx, 10
    xor  cx, cx

pw_extract:
    xor  dx, dx
    div  bx
    push dx
    inc  cx
    test ax, ax
    jnz  pw_extract

pw_print:
    pop  dx
    add  dl, '0'
    mov  ah, 02h
    int  21h
    loop pw_print

    pop dx
    pop cx
    pop bx
    pop ax
    ret
