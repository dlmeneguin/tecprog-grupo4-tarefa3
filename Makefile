# O Makefile abaixo implementa os alvos make all, run, test e clean:

# Gera o objetos .o de 64 bits:
FLAGS = -f elf64
# O código-fonte do projeto:
SRC = tarefa3-Grupo4.asm
# Objetos .o do código-fonte do projeto:
OBJETOS = $(SRC:.asm=.o)
# Testes .txt divididos entre entradas e saídas esperadas
TESTES = $(wildcard testes/*.txt)
SAIDAS = $(wildcard testes/*saida.txt)
ENTRADAS = $(filter-out $(SAIDAS),$(TESTES))
NOMES = $(notdir $(ENTRADAS:%.txt=%))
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

# Remove os .o, executáveis e saídas geradas
clean:
	rm -rf $(OBJETOS) $(PROGRAMA) resultados

# Compila o .asm e roda a bateria de testes em ENTRADAS
test: $(PROGRAMA)
	@mkdir -p resultados
	@for name in $(NOMES); do \
		printf 'testes/%s.txt\nresultados/%s.txt\n' $$name $$name | ./$(PROGRAMA) > /dev/null; \
		diff -q resultados/$${name}.txt testes/$${name}_saida.txt  && echo "$${name}: PASSOU" || echo "$${name}: FALHOU"; \
	done

# Receitas falsas pros alvos de interface
.PHONY: all run test clean
