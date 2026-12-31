# SolidaryTech — Forecast mensal de infraestrutura

**Status:** em elaboração — preços unitários e premissas de uso pendentes.
**Cenário:** produção em us-east-1, em USD por mês.
**Escopo:** configuração atual do Terraform. O ensaio na Academy e o DR
serão estimados separadamente. Projeção, não cobrança observada.

| Item | Configuração confirmada | Quantidade mensal a usar | Preço unitário e referência | Custo mensal |
|---|---|---|---|---|
| EKS — cluster | 1 cluster | Horas de execução: a definir | Pendente | Pendente |
| EKS — nós | 1 t3.medium sob demanda no cenário base; máximo 3 | Horas do nó base: a definir | Pendente | Pendente |
| EKS — disco dos nós | Tamanho não identificado no código revisado | Capacidade e tipo: a confirmar | Pendente | Pendente |
| RDS — instâncias | 2 db.t4g.micro Single-AZ | Horas de cada instância: a definir | Pendente | Pendente |
| RDS — armazenamento e backup | 20 GiB gp3 iniciais por instância; retenção de 7 dias | Armazenamento inicial e volume de backup cobrável, se houver | Pendente | Pendente |
| ECR | 3 repositórios | Armazenamento de imagens e transferência aplicável: a estimar | Pendente | Pendente |
| SQS | Fila principal e DLQ; espera de recebimento de 20 s | Chamadas de envio, recebimento e exclusão, incluindo novas tentativas: a estimar | Pendente | Pendente |
| DynamoDB | PAY_PER_REQUEST com PITR habilitado | Leituras, escritas, armazenamento e PITR: a estimar | Pendente | Pendente |
| State Terraform | Bucket S3 e chave KMS declarados no bootstrap | Armazenamento e operações S3 e KMS: a estimar | Pendente | Pendente |
| Rede | NAT e VPC endpoints desabilitados no código atual | Transferência e eventual balanceador: a confirmar. Conectividade do EKS privado: estimar à parte quando definida | Pendente | Pendente |

## Como calcular

Para cada item, alinhar a unidade do uso com a unidade do preço e calcular
**quantidade mensal × preço unitário**. Se uma linha tiver mais de um tipo
de cobrança, separar em sublinhas. Registrar a origem e a data de cada preço.
Não apresentar custo total enquanto houver itens do cenário base pendentes.

## Recomendação de otimização

Manter o long polling do SQS, já configurado com espera de 20 segundos.
No ensaio, observar os recebimentos vazios para avaliar a oportunidade de
reduzir chamadas. Não assumir economia antes da verificação.

## Fora do cenário base

Os módulos backup e budgets não são chamados pelas raízes Terraform revisadas.
Estimar a infraestrutura de DR separadamente quando ela for definida.