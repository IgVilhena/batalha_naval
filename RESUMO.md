# Batalha Naval Multiplayer: resumo do projeto

**Disciplina:** Programação Mobile, Projeto Final

**Integrantes:** Igor Cecim, Andrey Lorival, Andrey de Matos e Eduardo Aragão

## 1. Conceito

Adaptação própria do clássico Batalha Naval: competitivo, por turnos, para dois
jogadores humanos em aparelhos diferentes.

## 2. Regras

1. Um jogador cria a sala e passa o código de 4 caracteres. O outro entra com ele.
2. Cada um posiciona 4 navios em um mar 8x8: porta-aviões (4 casas), cruzador (3),
   submarino (3) e bote (2). Navios não podem se sobrepor.
3. Na sua vez, o jogador atira em uma casa do mar inimigo. Acertou, atira de novo.
   Deu água, passa a vez.
4. Vence quem afundar toda a frota inimiga. Sair no meio conta como desistência.
5. Na revanche, quem começa alterna.

## 3. Tecnologia

| Item | Escolha |
|---|---|
| Aplicativo | Flutter (Android) |
| Estado da partida | Cloud Firestore |
| Identificação | Firebase Authentication, login anônimo |
| Monitoramento | Firebase Crashlytics |
| Custo | Zero (plano Spark) |

## 4. Arquitetura de comunicação

```
 Aparelho A                                       Aparelho B
     │  transação (tiro)        tempo real (snapshots) ▲
     ▼                                                 │
 ┌─────────────────────────────────────────────────────────┐
 │ Firestore: rooms/{código}                               │
 │ status, jogadores, frotas, tiros, vez, vencedor         │
 └─────────────────────────────────────────────────────────┘
```

- **Fonte única da verdade:** cada partida é um documento. A tela só desenha o que
  está nele.
- **Tempo real:** os dois aparelhos escutam o documento com `snapshots()`.
- **Consistência:** toda ação é uma transação. Ela lê a sala, confere as regras do
  jogo e grava tudo de uma vez. Se a sala mudar nesse meio-tempo, a transação se
  repete com os dados novos.
- **Fases:** `waiting` (espera) → `placing` (posicionar navios) → `playing` (tiros) →
  `finished` (fim). A revanche volta para `placing`.
- **Segurança:** as regras do Firestore só aceitam ações dos dois jogadores da sala,
  um tiro por vez e só de quem está na vez.
- **Retorno:** o identificador anônimo continua no aparelho, então quem fechar o app
  volta à partida com o mesmo código.
- **Limitação conhecida:** o app calcula o resultado do tiro, então a posição dos
  navios inimigos chega ao aparelho, embora só apareça na tela no fim. Esconder de
  verdade exigiria um servidor próprio, que a atividade não pede.

## 5. Firebase Crashlytics

| | O que é | Exemplo no app |
|---|---|---|
| **Crash (fatal)** | Falha não tratada | Botão "Crash" da tela de testes |
| **Erro não fatal** | Exceção tratada, o app continua | Falha de rede durante um tiro |
| **Evento de uso** | Ação do usuário, sem erro | "Partida iniciada": papel do Analytics, não do Crashlytics |

**O que o app envia:** erros do Flutter e erros assíncronos não tratados (fatais) e
falhas do Firestore (não fatais). Cada relatório leva o código da sala, o número do
jogador, o status da sala e o histórico de ações. Nenhum dado pessoal é enviado.

**Dados disponíveis para diagnóstico:** tipo do erro, stack trace, momento, versão do
app, aparelho, versão do Android, chaves, registros e número de usuários afetados.

**Como ajuda na manutenção:** o stack trace mostra onde falhou e o contexto da partida
mostra como reproduzir. A contagem por versão indica o que corrigir primeiro e se a
correção funcionou.

Os testes de falha ficam só nas versões de desenvolvimento do app.
