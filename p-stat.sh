#!/usr/bin/env bash

# Modo das flags
MODO="${1:---all}"

case "$MODO" in
--help|-h)
        cat << 'EOF'
P-Stat - O gerenciador de processos

--help, -h  Ajuda
--cpu, -c   Consumo de CPU
--ram, -r   Consumo de RAM
--grep, -g  Processo específico
EOF
exit 0
;;
--cpu|-c)
MODO="cpu"
;;
--ram|-r)
MODO="ram"
;;
--grep|-g)
MODO="grep"
;;
--all)
MODO="all"
;;
*)
echo "Flag inválida. Use: p-stat --help"
exit 1
;;
esac

# Variável importante
diretorio="/proc"

# Coletando CLK_TCK da CPU
CLK_TCK=$(getconf CLK_TCK)

# Arrays importantes
declare -A CPU_INICIAL
declare -A INICIO_INICIAL
declare -A CPU_PERCENT
declare -A CACHE_USUARIO

# Função da exibição dos processos
exibicao() {

while IFS='|' read -r PID USR CPU RAM CMD; do
[[ -z "$PID" ]] && continue

printf "%-8s %-12s %-10s %-12s %s\n" \
"$PID" "$USR" "$CPU" "$RAM" "$CMD"
done
}

# Função de relógio em centésimos de segundo
ler_uptime() {
local tempo segundos fracao

read -r tempo _ < /proc/uptime

segundos=${tempo%%.*}
fracao=${tempo#*.}
fracao="${fracao}00"
fracao="${fracao:0:2}"

UPTIME_CS=$((10#$segundos * 100 + 10#$fracao))
}

# Leitura direta de /proc/PID/stat
ler_stat() {
local linha="$1"

[[ -r "$linha" ]] || return 1

IFS= read -r linha < "$linha" || return 1

linha="${linha##*) }"

local -a campos
read -r -a campos <<< "$linha"

TICKS=$((campos[11] + campos[12]))
INICIO=${campos[19]}
}

# Primeira coleta de CPU
cpu_first() {
ler_uptime
UPTIME_INICIAL=$UPTIME_CS

for PROCESSO in "$diretorio"/[0-9]*; do
[[ -d "$PROCESSO" ]] || continue

PID="${PROCESSO##*/}"

ler_stat "$PROCESSO/stat" || continue

CPU_INICIAL[$PID]=$TICKS
INICIO_INICIAL[$PID]=$INICIO
done
}

# Segunda coleta de CPU
cpu_second() {
ler_uptime

local intervalo=$((UPTIME_CS - UPTIME_INICIAL))
((intervalo > 0)) || return

for PROCESSO in "$diretorio"/[0-9]*; do
[[ -d "$PROCESSO" ]] || continue

PID="${PROCESSO##*/}"

[[ -n "${CPU_INICIAL[$PID]+x}" ]] || continue

ler_stat "$PROCESSO/stat" || continue

# Confere se é a mesma instância do processo
[[ "$INICIO" == "${INICIO_INICIAL[$PID]}" ]] || continue

local anterior=${CPU_INICIAL[$PID]}
local diferenca=$((TICKS - anterior))

((diferenca >= 0)) || continue

# CPU em décimos de porcentagem
local divisor=$((CLK_TCK * intervalo))
local resultado=$(( (diferenca * 100000 + divisor / 2) / divisor ))

CPU_PERCENT[$PID]="$((resultado / 10)).$((resultado % 10))"
done
}

# Identificação de usuário com cache
obter_usuario() {
local uid="$1"

if [[ -n "${CACHE_USUARIO[$uid]+x}" ]]; then
USR="${CACHE_USUARIO[$uid]}"
return
fi

local entrada
entrada=$(getent passwd "$uid")

if [[ -n "$entrada" ]]; then
USR="${entrada%%:*}"
else
USR="$uid"
fi

CACHE_USUARIO[$uid]="$USR"
}

# Coleta de CPU
cpu_first

sleep 1

cpu_second

# Cabeçalho da interface
printf "%-8s %-12s %-10s %-12s %s\n" \
    "PID" "USR" "CPU (%)" "RAM (MB)" "CMD"

printf '\n'

# Coleta de informações dos processos
declare -a PROCESSOS=()
for PROCESSO in "$diretorio"/[0-9]*; do
[[ -d "$PROCESSO" ]] || continue

PID="${PROCESSO##*/}"

STATUS="$PROCESSO/status"
COMANDO="$PROCESSO/cmdline"

[[ -r "$STATUS" ]] || continue

UID_PROCESSO=""
RAM=0

# Lê UID e RAM na mesma passagem
while read -r CAMPO VALOR RESTO; do
case "$CAMPO" in
Uid:)
UID_PROCESSO="$VALOR"
;;
VmRSS:)
RAM="$VALOR"
;;
esac
done < "$STATUS"

[[ -n "$UID_PROCESSO" ]] || continue

# Usuário
obter_usuario "$UID_PROCESSO"

# RAM com uma casa decimal
RAM_MB=$(( (RAM * 10 + 512) / 1024 ))
RAM_MB="$((RAM_MB / 10)).$((RAM_MB % 10))"

# Comando
CMD=""

if [[ -r "$COMANDO" && -s "$COMANDO" ]]; then
IFS= read -r -d '' CMD < "$COMANDO" || :
CMD="${CMD##*/}"
fi

if [[ -z "$CMD" ]]; then
while read -r CAMPO VALOR RESTO; do
if [[ "$CAMPO" == "Name:" ]]; then
CMD="$VALOR"
break
fi
done < "$STATUS"
fi

# CPU
CPU="${CPU_PERCENT[$PID]:-N/A}"

PROCESSOS+=("$PID|$USR|$CPU|$RAM_MB|$CMD")

done

case "$MODO" in

all)
exibicao < <(
printf '%s\n' "${PROCESSOS[@]}"
)
;;

ram)
exibicao < <(
printf '%s\n' "${PROCESSOS[@]}" |
sort -t'|' -k4,4nr |
head -n 9
)
;;

cpu)
exibicao < <(
printf '%s\n' "${PROCESSOS[@]}" |
sort -t'|' -k3,3nr |
head -n 9
)
;;

grep)
if [[ -z "$2" ]]; then
echo "Uso: p-stat --grep NOME ou PID"
exit 1
fi

exibicao < <(
printf '%s\n' "${PROCESSOS[@]}" |
grep -iF -- "$2"
)
;;

esac
