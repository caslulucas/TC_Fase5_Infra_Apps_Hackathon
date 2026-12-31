# SolidaryTech — Ensaio de recuperação regional e validação da Fase 5

**Status:** código da trava de DR validado localmente; recuperação na AWS não executada.
**Ordem:** desenvolver a etapa 16 → ensaiar de ponta a ponta na AWS Academy →
corrigir e repetir os trechos afetados → executar o roteiro validado na conta
pessoal e gravar a apresentação final.

## Estratégia e configuração

Espelho regional sob demanda via Terraform, com restauração dos bancos NGO e
Donation a partir de snapshots. A estratégia segue a Opção B do enunciado.
O secundário não fica permanentemente ativo e não há failover automático.

- Primário: `us-east-1`.
- Secundário: `us-west-2`, nas zonas `us-west-2a` e `us-west-2b`.
- State primário: `solidarytech/production/terraform.tfstate`.
- State de DR: `solidarytech/dr/terraform.tfstate`.
- Os buckets dos exemplos são placeholders. Confirmar o bucket real, sua
  região e as permissões em cada conta. A região do backend corresponde ao
  bucket; `aws_region` define onde a infraestrutura será criada.
- `ca632e9`: trava de restauração do RDS e teste com provider simulado.
  Resultado: `3 passed, 0 failed`. Isso não comprova restauração na AWS.

## 1. Pré-requisitos — executar somente após a etapa 16

- [ ] Registrar os commits exatos de Infra Apps e GitOps e as versões das
      ferramentas. Usar as mesmas revisões na conta pessoal ou revalidar
      qualquer mudança antes de gravar.
- [ ] Confirmar conta, perfil AWS, regiões, zonas, permissões e bucket/chave
      do state. Não migrar o state primário para o DR. Verificar permissões
      de RDS e KMS para copiar e restaurar os snapshots criptografados.
- [ ] Verificar acesso administrativo ao EKS privado, conectividade dos
      serviços e acesso ao ECR e demais dependências. Preparar endpoints e
      Secrets por ambiente sem versionar credenciais.
- [ ] Definir no PCN as metas de RTO e RPO para os dados de doações. Preparar
      dados fictícios e identificáveis para todos os testes.
- [ ] Antes da execução na conta pessoal, verificar saldo e cobertura
      dos créditos. Estimar a janela completa, do provisionamento à limpeza,
      incluindo cópias de snapshots e uma possível repetição da demo.

## 2. Validar o primário de ponta a ponta

| Frente | Execução e evidência esperada | Status inicial |
| --- | --- | --- |
| Fundação DevOps | Provisionar rede, cluster, bancos e mensageria via Terraform. Mostrar os Dockerfiles dos três serviços, pipeline com testes, SAST/SCA e build, e confirmar a publicação das imagens nos destinos corretos do ECR. Sincronizar pelo Argo CD, sem deploy manual via `kubectl`. Executar operações funcionais de NGO, Donation e Volunteer, não só health checks. Mostrar a stack de observabilidade coletando dados e um trace distribuído no APM. | Pendente |
| SRE | Documentar o SLA e pelo menos dois SLIs do Donation baseados nas Golden Metrics, com um SLO para cada. Gerar tráfego controlado e mostrar as métricas, os SLOs calculados e o painel dedicado a SLOs e consumo do Error Budget. Capturar os alertas e registrar como a observabilidade e a automação ajudaram na recuperação e no MTTR, sem inventar redução. | Pendente |
| FinOps | Verificar as tags do primário: `Project=SolidaryTech`, `Environment=Production` e `CostCenter=NGO-Core`. Mostrar métricas de CPU/memória e os requests/limits efetivos via GitOps. Revisar `docs/finops/forecast-mensal.md` e identificar pelo menos uma recomendação prática de otimização nativa. Se o HPA entrar na demo, exercitar o escalonamento no ensaio. | Pendente |
| ITSM/AIOps | Confirmar que a detecção automática de anomalias do APM está ativa e exercitá-la com uma falha controlada. Guardar o alerta e registrar triagem, resposta, recuperação, post-mortem e comunicação aos stakeholders. Se a anomalia não for detectada, registrar a lacuna e repetir após o ajuste. | Pendente |
| Segurança e DR | Mostrar o PCN executivo com as metas de RTO/RPO, provisionar o espelho e demonstrar uma operação de doação no secundário com os dados restaurados. | Pendente |

## 3. Ensaiar a recuperação regional

1. **Preparar os dados.** Criar um registro identificável em NGO e outro em
   Donation no primário. Guardar IDs e horários em UTC. Gerar os dois
   snapshots, copiá-los para `us-west-2` antes da falha simulada e aguardar
   ambas as cópias ficarem disponíveis. Registrar o ponto de recuperação
   do snapshot de origem, não apenas a hora em que a cópia terminou.
2. **Preparar o destino.** Preencher o backend real de DR e o perfil
   `dr.tfvars` da conta. Manter `dr_restore_required = true` e preencher
   `dr_rds_snapshots.ngo` e `dr_rds_snapshots.donation` com os IDs das cópias.
   Não versionar segredos, arquivos de state nem planos.
3. **Simular a indisponibilidade e provisionar o espelho.** Marcar `T0` no
   início da simulação, sem destruir o primário. Antes de aplicar, conferir
   conta, região, state exclusivo de DR, o snapshot correto para cada banco
   e que o plano não altera recursos primários. Registrar o comando único
   de provisionamento Terraform que funcionou, junto dos pré-requisitos.
   Não apresentar esse comando como se ele também copiasse os snapshots
   ou redirecionasse o tráfego.
4. **Validar pela aplicação.** Sincronizar via Argo CD usando as imagens,
   endpoints e Secrets do destino. Consultar os registros recuperados em
   NGO e Donation e executar uma nova doação de teste. Confirmar que as
   chamadas chegam ao secundário. Testar Volunteer e registrar separadamente
   o que foi recuperado no DynamoDB e o que aconteceu com as mensagens no
   SQS. Se algum fluxo depender do primário ou não for recuperado, não
   marcar a recuperação integral como aprovada.
5. **Medir e guardar evidências.** Marcar `T1` quando a nova doação funcionar
   no secundário. Registrar o tempo de recuperação observado (`T1 − T0`) e,
   quando verificável, a diferença entre `T0` e o último ponto recuperável
   confirmado. Comparar com as metas de RTO/RPO do PCN. Não declarar como
   medido o que o teste não demonstrou. Omitir credenciais e dados pessoais.
6. **Limpar.** Remover apenas os recursos temporários da conta e do state
   corretos. Planejar a limpeza dos RDS com proteção contra exclusão e
   decidir quais snapshots manter. Conferir os recursos que ficaram e
   confirmar que a operação de DR não alterou o primário.

## 4. Guardar o passo a passo para a conta pessoal

Para cada teste, registrar: comando ou ação exata, parâmetros a substituir,
resultado esperado, resultado observado, evidência e correção aplicada.
Classificar como `Aprovado`, `Falhou` ou `Não validado`. Se a Academy impedir
uma execução, anotar a restrição e manter o item como `Não validado`.

Na conta pessoal, trocar somente os parâmetros da conta: perfil, buckets,
roles, chaves KMS, IDs de snapshots, endpoints e Secrets. Preservar a ordem,
os cenários e os critérios. Se houver mudança de código ou de procedimento,
revalidar o trecho afetado antes da gravação.

- [ ] **Repositório:** Terraform com tags, manifests GitOps com requests/limits
      e pipelines DevSecOps versionados.
- [ ] **Vídeo de até 20 minutos:** apresentar arquitetura, PCN e estratégia
      financeira; mostrar pipeline, Argo CD, Terraform ou evidência de
      recursos com tags, traces, alertas, painel SRE e DR em ação. No ensaio,
      cronometrar a mesma sequência que entrará na gravação.
- [ ] **Relatório PDF:** incluir nomes, RMs, usernames e links do código e do
      vídeo; definições de SLI/SLO/SLA; forecast e evidência das tags; PCN com
      RTO/RPO e estratégia de DR; e ciclo de incidentes ITSM/AIOps. Vincular
      cada requisito à evidência correspondente.