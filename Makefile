# O Makefile abaixo implementa os alvos make all, run e clean:

# Gera o os objetos .o de 64 bits:
FLAGS = -f elf64
# O código-fonte do projeto:
SRC = tarefa3-Grupo4.asm
# Objetos .o do código-fonte do projeto:
OBJETOS = $(SRC:.asm=.o)
# Nome do executável do projeto:
PROGRAMA = tarefa3

# O alvo padrão, compila o arquivo .asm
all: $(PROGRAMA)

# Alvo do executável, linka o .o
$(PROGRAMA): $(OBJETOS)
	ld -o $@ $^

# Alvo dos .asm, compila com nasm
%.o: %.asm
	nasm $(FLAGS) $< -o $@

# Roda o executável gerado pelo alvo all
run: $(PROGRAMA)
	./$(PROGRAMA)

# Remove os .o e executáveis gerados
clean:
	rm -f $(OBJETOS) $(PROGRAMA)

# Receitas falsas pros alvos de interface
.PHONY: all run clean
