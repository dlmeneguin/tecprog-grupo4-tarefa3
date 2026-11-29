default rel
global _start

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    msg_saida   db "Digite o nome do arquivo de saída: ", 0
    msg_erro db "Um erro ocorreu.", 10, 0
    msg_erro_abrir_arquivo: db "Erro na abertura do arquivo, verifique o nome fornecido e em qual diretório ele está", 10, 0
    msg_erro_fechar_arquivo: db "Erro no fechamento do arquivo", 10, 0
    msg_erro_leitura_terminal: db "Erro na leitura da string no terminal", 10, 0
    msg_erro_leitura_arquivo: db "Erro na leitura no arquivo", 10, 0
    tam_max equ 1024


section .bss
    nome_entrada resb tam_max
    nome_saida   resb tam_max
    byte_arq     resq 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

section .text

_start:
    ; Solicita e lê o nome do arquivo de entrada
    push msg_entrada
    call escreve_string

    push tam_max
    push nome_entrada
    call le_string

    ; Solicita e lê o nome do arquivo de saída
    push msg_saida
    call escreve_string

    push tam_max
    push nome_saida
    call le_string

    ; Abre o arquivo de entrada e armazena o descritor
    push 0
    push nome_entrada
    call abre_arquivo
    mov [descr_entrada], rax

    ; Cria o arquivo de saida e armazena o descritor
    push 577
    push nome_saida
    call abre_arquivo
    mov [descr_saida], rax

    .loop:
        ; Lê todos os bytes referentes ao próximo caractere do arquivo de entrada
        push byte_arq
        push qword [descr_entrada]
        call le_caractere_arquivo
        cmp rax, 0              ; Verifica se chegou no fim do arquivo
        jz .fim

        ; Gera o codepoint do caractere lido
        push byte_arq
        push rax                ; rax := número de bytes lidos
        call gera_int_unicode

        ; Gera a string com a representação hexadecimal
        push buffer_hex
        push rax                ; rax := codepoint do caractere
        call gera_string_hexadecimal

        ; Imprime essa string no arquivo de saída
        push buffer_hex
        push qword [descr_saida]
        call grava_string_arquivo
    
        jmp .loop

    .fim:

    ; Fecha os arquivos de entrada e saída e finaliza o programa
    push qword [descr_entrada]
    call fecha_arquivo

    push qword [descr_saida]
    call fecha_arquivo

    jmp fim_programa

; ---------------------------------------------------------------------------
; le_string
; Lê uma string da StdIn
; Argumentos: buffer_string -> endereço alocado para receber a string
;             tam_max -> inteiro que representa o limite do buffer
; Retorno: (RAX) quantidade de caracteres lidos
; ---------------------------------------------------------------------------
le_string:
    push rbp
    mov rbp, rsp

    xor rdi, rdi
    mov r9, [rbp + 24] ; Guarda o tam_max
    dec r9 ; Garante que aponta pro último caractere do buffer caso todo seu espaço seja utilizado
    mov rsi, [rbp + 16] ; Guarda o endereço do buffer
    mov rdx, 1 ; Garante que a string é lida byte por byte
    mov r8, 0 ; Contador de caracteres lidos até o momento

    ; Le os caracteres da string byte por byte até chegar num LF ou no tamanho máximo
    .loop:
        xor rax, rax
        cmp r8, r9 ; Se tiver chegado no limite, finaliza
        jz .fim
        syscall

        ; Se rax for zero, chegou no fim do arquivo. Se for negativo, dá erro
        cmp rax, 0
        jge .leitura_valida
        push msg_erro_leitura_terminal
        call erro

    .leitura_valida:
        jz .fim

        ; Se for LF, finaliza; o \n será sobrescrito pelo caractere nulo em .fim
        cmp byte [rsi], 10
        jz .fim

        ; Avança o ponteiro do buffer e o contador de caracteres
        inc rsi
        inc r8
        jmp .loop

    .fim:
        mov byte [rsi], 0 ; Coloca NUL apos o último caractere
        mov rax, r8 ; Faz RAX retornar o número de caracteres
        pop rbp
        pop r8
        times 2 pop rcx ; Retira os argumentos recebidos da pilha
        push r8 ; Devolve o endereço de retorno na _start
        ret

; ---------------------------------------------------------------------------
; escreve_string
; Escreve uma string na StdOut
; Argumentos: msg -> endereço da mensagem
; ---------------------------------------------------------------------------
escreve_string:
    push rbp
    mov rbp, rsp

    mov rdx, 0 ; Guarda o tamanho da string
    mov rsi, [rbp + 16] ; Guarda o endereço da mensagem

    ; Calcula o tamanho da string
    .loop:
        cmp byte [rsi + rdx], 0 ; Se não estiver no final da string, incrementa
        jz .print
        inc rdx
        jmp .loop

    .print:
        mov rax, 1
        mov rdi, 1
        syscall

    pop rbp
    pop r8
    pop rcx             ; Retira o argumento recebido da lista
    push r8             ; Devolve o endereço de retorno na _start
    ret

; ---------------------------------------------------------------------------
; abre_arquivo
; Abre ou cria um arquivo com base nas flags recebidas
; Argumentos: nome_arquivo -> nome do arquivo a ser aberto
;             modo_abertura -> flags utilizadas na abertura do arquivo
; Retorno: (RAX) descritor do arquivo aberto
; ---------------------------------------------------------------------------
abre_arquivo:
    pop r8

    mov rax, 2
    pop rdi ; Guarda o nome do arquivo
    pop rsi ; Guarda as flags de abertura
    mov rdx, 438 ; Caso esteja criando um arquivo, setta as permissões(rw- para owner, grupo e usúario)
    syscall

    test rax, rax
    jns .fim ; Se rax < 0, houve erro na abertura do arquivo
    push msg_erro_abrir_arquivo
    call erro

    .fim:
        push r8
        ret

; ---------------------------------------------------------------------------
; fecha_arquivo
; Fecha um arquivo pelo descriptor recebido
; Argumentos: descritor_arquivo -> descritor do arquivo a ser fechado
; ---------------------------------------------------------------------------
fecha_arquivo:
    pop r8

    mov rax, 3
    pop rdi ; Guarda o descriptor
    syscall

    test rax, rax
    jns .fim ; Se rax < 0, houve erro no fechamento do arquivo
    push msg_erro_fechar_arquivo
    call erro

    .fim:
        push r8
        ret


; Retorna o ponteiro da string no rax e o tamanho dela no rdx
gera_string_hexadecimal:
    ; Recolhe o endereço de retorno
    pop rsi

    ; Recolhe os parâmrtros
    pop rcx ; inteiro codepoint a ser levado para base hexadecimal
    pop rax ; ponteiro do buffer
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
    pop r8 ; Inteiro
    pop rdx ; Ponteiro do buffer

    ; Faz a análise do primeiro byte
    movzx rax, byte [rdx]
    inc rdx
    ; Se só tiver um byte, ele já é o code point
    cmp r8, 1
    jle .pronto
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

; ----------------------------------------------------------------------
; Lê um byte do arquivo de entrada
; Argumentos: descritor do arquivo
;             endereço de memória de byte_arq para salvar o que foi lido
; Retorno: (RAX) número de bytes lidos
;          byte_arq possui o que foi lido
; ----------------------------------------------------------------------
le_byte_arquivo:
    
    ; Mantém uma pilha temporária durante a execução da função
    push rbp
    mov rbp, rsp

    ; Lê o primeiro byte
    xor rax, rax
    mov rdi, [rsp + 16]     ; Guarda o descritor do arquivo
    mov rsi, [rsp + 24]     ; Guarda o endereço de byte_arq
    mov rdx, 1
    syscall

    ; Identifica se houve algum erro
    cmp rax, 0
    jge .leitura_valida
    push msg_erro_leitura_arquivo
    call erro

    ; Restaura a pilha e retorna
    .leitura_valida:
        pop rbp
        pop r8
        times 2 pop rcx     ; Retira os parâmetros dessa subrotina da pilha
        push r8             ; Devolve o endereço de retorno na _start
        ret


; ----------------------------------------------------------------------
; Lê todos os bytes referentes a um caractere
; Argumentos: descritor do arquivo
;             endereço de memória de byte_arq para salvar o que foi lido
; Retorno: (RAX) número de bytes lidos (0 a 4)
;          byte_arq possui o que foi lido
; ----------------------------------------------------------------------
le_caractere_arquivo:

    ; Gerenciamento da pilha
    pop r8
    pop rdi                 ; Guarda o descritor do arquivo
    pop rsi                 ; Guarda o endereço de byte_arq
    push r8

    ; Lê o primeiro byte
    push rsi
    push rdi
    push rsi
    push rdi
    call le_byte_arquivo
    cmp rax, 0              ; Verifica se está no final do arquivo
    jz .eof

    ; Verifica quantos bytes devem lidos, no total
    push qword [rsi]
    call n_bytes_caractere
    mov r9, rax             ; Iterador no loop
    mov rbx, rax            ; Guarda o total de bytes lidos
    pop rdi
    pop rsi
    mov rdx, 1

    ; Lê os bytes que faltam
    .loop:
        dec r9                 ; r9 guarda quantos bytes faltam ler
        cmp r9, 0              ; Se for zero, já leu todos os bytes necessários
        jz .atualizar_rax
        xor rax, rax
        inc rsi                 ; Evita sobrescrever o caractere já lido
        syscall
        jmp .loop

    .atualizar_rax:
        mov rax, rbx            ; rax := número de bytes lidos
        jmp .fim

    .eof:
        times 2 pop rbx         ; Libera a pilha para acessar o endereço de retorno

    .fim:
        ret


; ----------------------------------------------------
; Escreve o codepoint no arquivo de saída
; Argumentos: descritor do arquivo
;             endereço na memória do buffer
; ----------------------------------------------------
grava_string_arquivo:

    ; Gerencia a pilha
    pop r8
    pop rdi                 ; Recebe o descritor do arquivo
    pop rsi                 ; Recebe o endereço do buffer
    mov rdx, 1

    ; Escreve os caracteres != \0 no arquivo
    .loop:
        cmp byte [rsi], 0   ; Verifica se é o caractere nulo; sem sim, sai do loop
        jz .fim
        mov rax, 1
        syscall             ; Escreve o caractere atual no arquivo
        inc rsi             ; Atualiza o endereço para o próximo caractere
        jmp .loop

    .fim:
        push r8
        ret

erro:
    pop rbx                 ; Garante que o endereço da string a ser imprimida esteja no topo da pilha
    call escreve_string
    mov rax, 60
    mov rdi, 1
    syscall

fim_programa:
    mov rax, 60
    mov rdi, 0
    syscall