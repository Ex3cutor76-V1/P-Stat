# P-Stat

P-Stat é um gerenciador de processos desenvolvido em bash.

## Como o P-Stat funciona?

O executável do P-Stat coleta informações de PID, usuário, consumo de RAM e CPU, além do comando daquele processo através da própria pasta do Linux, o `/proc` e
exibe no terminal as informações coletadas.

## Sobre CPU

O consumo de CPU foi feito calculando o consumo de CPU por amostragem lendo o utime + stime (em ticks) de /proc/<PID>/stat duas vezes,
com 1 segundo de intervalo usando a diferença.
Como CLK_TCK (geralmente 100) que converte ticks em segundos e /proc/uptime fornece o tempo decorrido em centésimos, o percentual é: Δticks × 10000 / (CLK_TCK × Δcentésimos).
A implementação multiplica por 10 para armazenar décimos de porcentagem, arredondando com + divisor/2 antes da divisão inteira e exibe com uma casa decimal.
O valor é relativo a um core, portanto pode ultrapassar 100% em sistemas multicore. 
Processos iniciados ou encerrados dentro da janela aparecem como N/A ou são ignorados.

## Sobre RAM

O cálculo de consumo de RAM também existe no P-Stat que funcionaria da seguinte forma:
RAM = VmRSS de /proc/<PID>/status (kB) que é convertido com (VmRSS × 10 + 512) / 1024 e exibido com uma casa decimal.
a prática vale como RSS por processo (sem swap e com páginas compartilhadas contadas em cada um).

## Significado de cada sigla

![P-Stat Imagem](P-Stat.jpeg)

PID - É o PID do processo em si, é um ID para identificar o processo e sim seus números são únicos, naquele momento, eles são distribuidos pelo Kernel.

USR - É o usuário que executou aquele processo.

CPU - É a porcentagem de CPU que aquele processo está consumindo.

RAM - É o quanto em MiB aquele processo está consumindo.

CMD - É o comando daquele processo.

## Como instalar

```bash
git clone https://github.com/Ex3cutor76-V1/P-Stat.git
cd P-stat
```
Ai é só mover o executável para ```/usr/local/bin/``` usando o comando:
```bash
sudo mv p-stat /usr/local/bin/
```
## Comandos e sintaxe

```bash
p-stat <flag>
```

| Comando | Descrição |
|---------|-----------|
|`p-stat` | Mostra e lista todos os processos |
| `-h` ou `--help` | A ajuda do P-Stat |
| `-c` ou `--cpu` | Lista até 9 processos, focando em consumo de CPU |
| `-r` ou `--ram` | Lista até 9 processos, focando em consumo de RAM | 
| `-g` ou `--grep` | Lista o processo específico que o usuário procura |
| `-v` ou `--version` | Mostra a versão do P-Stat |
