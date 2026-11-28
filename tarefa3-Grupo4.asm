
; Esqueleto NASM x86-64 Linux

global _start

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    msg_saida   db "Digite o nome do arquivo de saída: ", 0

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

section .text

_start:
    ; TODO: solicitar e ler nome do arquivo de entrada
    ; TODO: solicitar e ler nome do arquivo de saída
    ; TODO: abrir arquivos usando abre_arquivo
    ; TODO: loop de leitura byte a byte
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; TODO: combinar bits para reconstruir o code point
    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
    ; TODO: fechar os arquivos e encerrar com sys_exit
    jmp fim_programa

; Retorna o ponteiro da string no rax e o tamanho dela no rdx
gera_string_hexadecimal:
    ; Recolhe o endereço de retorno
    pop rsi

    ; Recolhe os parâmrtros
    pop rax ; ponteiro do buffer
    pop rcx ; inteiro
    ; Coloca o ponteiro no final, adiciona NUL e 0x0A
    add rax, 15
    mov byte [rax], 0
    dec rax
    mov byte [rax], 10
    dec rax

    ; Prepara o rdx, ele será o contador do tamanho da string final
    mov rdx, 1

    ; Faz a 'leitura' do inteiro
    .loop:
        ; Copia o número para não perder ele
        mov r8, rcx
        ; Recolhe os últimos 4 bits, equivalente a um caractere hexadecimal
        and r8, 1111b
        ; Faz a conversão e guarda na string
        cmp r8, 10
        jge .letra

        add r8, '0'
        jmp .fim
        .letra:
            add r8, "A" - 10

        .fim:
            ; Grava na string
            mov [rax], r8b
            dec rax
            inc rdx

        ; Verifica se o rax acabou, se não, executa de novo
        shr rcx, 4
        test rcx, rcx
        jnz .loop

    ; Adiciona o 0x
    mov byte [rax], 'x'
    inc rdx
    dec rax
    mov byte [rax], '0'
    inc rdx

    ; Desloca a string de volta para o começo do buffer
    ; Calcula o início original do buffer usando o tamanho (RDX):
    lea r8, [rax + rdx]
    sub r8, 15

    .alinha:
        mov cl, [rax]
        mov [r8], cl
        inc rax
        inc r8
        test cl, cl
        jnz .alinha

    ; Retorna
    sub rax, 16
    push rsi
    ret

; Dado o primeiro byte, retorna quantos (n) bytes aquele caractere tem, ou seja mais n-1 bytes devem ser lidos
n_bytes_caractere:
    ; Recolhe o endereço de retorno
    pop rsi

    ; Recolhe o parâmetro, apenas os últimos 8bits
    pop rax
    and rax, 11111111b

    ; Verifica se é '0xxxxxxx'
    mov rdx, rax
    shr rdx, 7
    cmp rdx, 0
    jz .um

    ; Verifica se é '110xxxxx'
    mov rdx, rax
    shr rdx, 5
    cmp rdx, 110b
    jz .dois

    ; Verifica se é '1110xxxx'
    mov rdx, rax
    shr rdx, 4
    cmp rdx, 1110b
    jz .tres

    ; Verifica se é '11110xxx'
    mov rdx, rax
    shr rdx, 3
    cmp rdx, 11110b
    jz .quatro

    .um:
        mov rax, 1
        jmp .fim

    .dois:
        mov rax, 2
        jmp .fim

    .tres:
        mov rax, 3
        jmp .fim

    .quatro:
        mov rax, 4
        jmp .fim

    .fim:
        push rsi
        ret

; Recebe como parâmtros um inteiro (1º) dizendo quantos bytes são e um buffer (2º) com aqueles bytes
gera_int_unicode:
    ; Recolhe o endereço de retorno
    pop rsi

    ; Recolhe os parâmetros
    pop rdx ; Ponteiro do buffer
    pop r8 ; Inteiro

    ; Faz a análise do primeiro byte
    movzx rax, byte [rdx]
    inc rdx
    ; Se só tiver um byte, ele já é o code point
    cmp r8, 1
    jz .pronto
    ; Se tiver mais de um, meu primeiro byte terá 7-n bits úteis
    mov rcx, 7
    sub rcx, r8

    ; Prepara a máscara de bits para 7-n bits úteis
    mov r9, 1
    shl r9, cl
    dec r9

    ; Aplica a máscara
    and rax, r9

    ; Finalizado o primeiro byte, iteramos o resto num loop fazendo o mesmo processso
    dec r8 ; n bytes restantes
    .loop:
        ; Joga o que eu já tenho pra esquerda
        shl rax, 6

        ; Lê o próximo byte
        movzx r9, byte [rdx]
        inc rdx
        and r9, 00111111b

        ; Coloca o codepoint desse byte no espaço que a gente abriu
        or rax, r9

        ; Roda o loop até acabarem os bytes
        dec r8
        jnz .loop

    .pronto:
        push rsi
        ret