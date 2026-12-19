# P-Stat

P-Stat é um gerenciador de processos desenvolvido em bash.

## Como o P-Stat funciona?

O executável do P-Stat coleta informações de PID, usuário, consumo de RAM e CPU, além do comando daquele processo através da própria pasta do Linux, o ```/proc``` e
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

## Como instalar

```bash
git clone 
