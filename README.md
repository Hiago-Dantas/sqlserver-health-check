# sqlserver-health-check

🇧🇷 Português · [🇺🇸 English](README.en.md)

Conjunto de **scripts T-SQL somente leitura** para um diagnóstico rápido de uma instância SQL Server, mais um runner em Python que executa todos e gera **um relatório HTML** destacando o que precisa de atenção.

> Projeto de estudo que reúne as consultas que mais uso no dia a dia de DBA: entender onde o servidor espera, achar a consulta que lê terabytes para devolver poucas linhas, revisar índices, compressão, backup e integridade.

## Scripts

| # | Script | Responde à pergunta |
|---|---|---|
| 01 | `wait_stats` | Onde o SQL Server passa o tempo esperando? (I/O, CPU, locks, memória) |
| 02 | `top_queries_by_reads` | Quais consultas mais leem páginas? (candidatas a índice/reescrita) |
| 03 | `missing_indexes` | Que índices o otimizador sugere? Já gera um rascunho de `CREATE INDEX` |
| 04 | `unused_indexes` | Quais índices só custam escrita e quase nunca são lidos? |
| 05 | `blocking` | Quem está bloqueando quem agora? |
| 06 | `implicit_conversions` | Quais planos têm `CONVERT_IMPLICIT` impedindo *seek*? |
| 07 | `compression_candidates` | Quais são os maiores objetos e qual a compressão atual? |
| 08 | `backup_status` | Algum banco sem full recente ou com backup de log atrasado? |
| 09 | `integrity_and_settings` | Quando foi o último `CHECKDB` bom? `PAGE_VERIFY`, `AUTO_SHRINK`, Query Store |
| 10 | `file_space` | Tamanho de arquivos, crescimento em % e espaço livre no volume |

Cada script tem um comentário no topo explicando como ler o resultado e pode ser usado sozinho no SSMS/Azure Data Studio.

## Runner (relatório HTML)

```bash
pip install -r requirements.txt
export MSSQL_CONN="DRIVER={ODBC Driver 18 for SQL Server};SERVER=localhost,1433;DATABASE=master;UID=usuario;PWD=senha;TrustServerCertificate=yes"

python runner/health_check.py --database MeuBanco --out relatorio.html
python runner/health_check.py --only 01,02,08          # só alguns scripts
```

Linhas com status como `CHECKDB OVERDUE`, `LOG BACKUP OVERDUE` ou `USE FIXED MB GROWTH` aparecem destacadas no relatório.

## Testando localmente com Docker

```bash
docker run -d --name sql -e ACCEPT_EULA=Y -e 'MSSQL_SA_PASSWORD=Sua_Senha_Forte1' -p 1433:1433 \
  mcr.microsoft.com/mssql/server:2022-latest
```

## Cuidados
- Tudo é leitura de DMVs e catálogo, mas os scripts 02 e 06 leem o *plan cache*: em servidores muito carregados, rode fora do pico.
- Estatísticas de uso de índice e de espera **zeram no restart**. Olhe `sqlserver_uptime_days` antes de remover um índice e guarde o script de criação para rollback.
- Sugestões de índice ausente são pistas, não ordens: junte sugestões parecidas e avalie o custo de escrita.

Compatível com SQL Server 2016 SP2 ou superior (testado no 2022).

## Licença
MIT
