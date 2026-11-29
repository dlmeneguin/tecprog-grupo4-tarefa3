# O Makefile abaixo implementa os alvos make all, run e clean:
# make all: o alvo padrão, compila o arquivo .asm
# make run: roda o executável gerado pelo alvo all
# make clean: remove os .o e executáveis gerados

FLAGS = -f elf64 -g -F dwarf
SRC = tarefa3-Grupo4.asm
OBJETOS = $(SRC:.asm=.o)
PROGRAMA = tarefa3

all: $(PROGRAMA)

$(PROGRAMA): $(OBJETOS)
	ld -o $@ $^

%.o: %.asm
	nasm $(FLAGS) $< -o $@

run: $(PROGRAMA)
	./$(PROGRAMA)

clean:
	rm -f $(OBJETOS) $(PROGRAMA)

.PHONY: all run clean
