---
title: "Você paga US$ 216/mês por um SFTP que recebe 2 arquivos por dia"
cover:
  image: /images/uploads/s3-files-vs-transfer-family-fim-do-sftp.jpeg
  alt: "Você paga US$ 216/mês por um SFTP que recebe 2 arquivos por dia"
date: 2026-12-26T17:34:05-03:00
description: |
  Tem um endpoint SFTP na sua conta AWS custando US$ 216 por mês. Ele recebe 2 arquivos por dia. Ninguém questiona há anos.

  Se isso soa familiar:
  ❌ Transfer Family ligado 24/7 cobrando por hora, use ou não
  ❌ Gambiarra de sync pra levar arquivo do SFTP pro S3
  ❌ Mais um componente pra monitorar e quebrar de madrugada
  ❌ Custo fixo que ninguém revisa porque "sempre foi assim"

  Isso não é integração. É assinatura esquecida.

  O S3 Files monta o bucket como filesystem e acessa direto, sem endpoint cobrando por hora. O Transfer Family virou nicho, não padrão.

  Quanto você acha que paga em endpoints SFTP que quase não usa?

  #AWS #S3 #Storage #DevOps
categories:
  - AWS
  - SRE
tags:
  - aws
  - s3
  - storage
  - sftp
  - transfer-family
keywords:
  - s3 files transfer family
  - sftp aws obsoleto
  - transfer family custo
  - migrar sftp s3
  - aws sftp alternativa
autoThumbnailImage: false
thumbnailImagePosition: top
---

Já escrevi aqui sobre o S3 Files e como ele permite montar um bucket como filesystem. Mas tem uma consequência dessa feature que merece um post próprio: o AWS Transfer Family SFTP, que sempre foi caro e trabalhoso de operar, ficou obsoleto para a maioria dos casos de uso.

<!--more-->

## O que o Transfer Family resolvia

O AWS Transfer Family nasceu para resolver um problema real: receber arquivos de parceiros, clientes e sistemas legados que falam SFTP, FTPS ou FTP, e depositar esses arquivos no S3.

O caso clássico: um parceiro envia um CSV diário via SFTP. Você precisava de um endpoint SFTP gerenciado que recebe o arquivo e grava no bucket. O Transfer Family fazia exatamente isso.

## O problema: custo e complexidade

O Transfer Family sempre teve dois problemas:

**Custo fixo alto:**

| Item | Custo aproximado |
|------|-----------------|
| Endpoint SFTP (por hora) | ~US$ 0,30/hora |
| Endpoint rodando 24/7 | ~US$ 216/mês só para existir |
| Transferência de dados | US$ 0,04/GB (upload e download) |

Repare: US$ 216/mês **só para o endpoint existir**, mesmo sem transferir um byte. Para quem recebe poucos arquivos por dia, isso é desproporcional.

**Complexidade operacional:**
- Gerenciar usuários SFTP e chaves SSH
- Configurar roles IAM para o mapeamento de diretórios
- Monitorar o endpoint
- Mais um componente para quebrar

## Como o S3 Files muda o jogo

Com o S3 Files, você monta o bucket diretamente como filesystem NFS no seu compute. A aplicação que antes dependia de SFTP para ler arquivos agora acessa direto:

```bash
# Antes: baixar via SFTP, processar, re-upload
sftp parceiro@transfer-endpoint.amazonaws.com
get arquivo.csv
# processar localmente
put resultado.csv

# Agora: montar e trabalhar direto
mount -t nfs4 bucket.s3.amazonaws.com:/ /mnt/dados
cat /mnt/dados/arquivo.csv
# processar e salvar direto
cp resultado.csv /mnt/dados/
```

Menos componentes, menos custo fixo, menos pontos de falha.

## Comparação direta

| Aspecto | Transfer Family SFTP | S3 Files |
|---------|---------------------|----------|
| Custo fixo | ~US$ 216/mês por endpoint | Sem custo de endpoint |
| Modelo de acesso | Protocolo SFTP/FTPS/FTP | Filesystem NFS |
| Gestão de usuários | Usuários SFTP + chaves SSH | IAM / permissões NFS |
| Componentes | Endpoint + IAM + S3 | S3 Files + S3 |
| Latência de acesso | Download completo | Byte-range, pre-fetch |
| Edição in-place | Não (download/upload) | Sim |

## Quando o SFTP ainda faz sentido

O S3 Files não mata o Transfer Family em todos os cenários. SFTP continua necessário quando:

1. **Parceiros externos** que só falam SFTP e você não controla o lado deles
2. **Sistemas legados** que têm o protocolo SFTP hardcoded
3. **Compliance** que exige o protocolo SFTP específico
4. **Push de terceiros** onde quem envia precisa de um endpoint SFTP para conectar

A diferença é que agora você usa SFTP só quando é **requisito externo**, não como solução padrão para acesso a arquivos interno.

## A migração na prática

Se você tem um Transfer Family rodando só para suas próprias aplicações acessarem arquivos no S3, a migração vale a pena:

1. Identifique quem consome o endpoint SFTP
2. Separe consumidores internos (sua infra) de externos (parceiros)
3. Para os internos: monte o S3 Files no compute e aponte a aplicação para o filesystem
4. Para os externos: mantenha o Transfer Family só para eles
5. Calcule a economia: cada endpoint eliminado são ~US$ 216/mês

## O cálculo que importa

Se você tinha 3 endpoints SFTP só para acesso interno, são ~US$ 648/mês eliminados. Em um ano, quase US$ 8.000. Para a maioria das empresas, isso justifica a migração só pelo custo, antes mesmo de considerar a redução de complexidade.

---

*O Transfer Family não morreu, mas foi rebaixado. De solução padrão para acesso a arquivos, passou a ser ferramenta de nicho para integração externa via SFTP. Se você usa Transfer Family para suas próprias aplicações lerem arquivos do S3, está pagando caro por algo que o S3 Files faz melhor e mais barato. Vale revisar sua conta.*
