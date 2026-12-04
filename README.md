# Batalha Naval multiplayer

Jogo para dois jogadores em aparelhos diferentes. Flutter, Cloud Firestore e
Firebase Crashlytics. Regras do jogo e arquitetura: [RESUMO.md](RESUMO.md).

O código e o Gradle já estão prontos. Falta ligar o app ao seu projeto Firebase.

## 1. Configurar o Firebase (plano gratuito Spark)

Em https://console.firebase.google.com:

1. **Criar projeto.** O Google Analytics é opcional.
2. **Adicionar app Android.** Em nome do pacote, use exatamente
   `com.projeto.batalha_naval`.
3. Baixe o `google-services.json` e salve em `android/app/` (ele não vai para o Git).
   Pule os passos de Gradle que o console mostra, pois já foram feitos.
4. **Authentication** > Método de login > ative **Anônimo**.
5. **Firestore Database** > Criar banco (modo de produção). Na aba **Regras**,
   cole o conteúdo de `firestore.rules` e publique.
6. **Crashlytics** > selecione o app > ative.

## 2. Gerar o APK

```
flutter pub get
flutter build apk --debug
```

O arquivo fica em `build/app/outputs/flutter-apk/app-debug.apk`. Instale-o nos
dois aparelhos. Use a versão debug na apresentação, porque a tela de testes do
Crashlytics não existe na versão release.

Com aparelhos conectados por USB ou emuladores, rode em cada um:

```
flutter devices
flutter run -d <id do aparelho>
```

## 3. Testar o Crashlytics (antes da aula)

1. Na tela inicial, toque no ícone de inseto.
2. Toque em **Erro não fatal** e depois em **Crash**. O app fecha.
3. Reabra o app: os relatórios são enviados ao reabrir.
4. Aguarde alguns minutos e abra o Crashlytics no console. Mostre o tipo do
   erro, a data, a versão (1.0.0), o stack trace, as chaves e os registros.

## 4. Roteiro da apresentação

1. Conceito, regras (botão **?**) e tecnologia.
2. Aparelho A cria a sala e aparelho B entra com o código.
3. Os dois tocam em **Sortear** e **Confirmar frota**. Joguem até o fim. Olhando
   as duas telas dá para acertar os alvos e terminar em cerca de 2 minutos.
4. Console do Firebase: o app registrado e a ocorrência no Crashlytics.
5. Explique o documento da sala, as transações e o uso do Crashlytics.

## Testes automáticos

```
flutter test
```

## Problemas comuns

| Sintoma | Solução |
|---|---|
| `File google-services.json is missing` | Passo 1.3. |
| `No matching client found for package name` | O pacote registrado no console está diferente. Passo 1.2. |
| "Ative o provedor Anônimo" | Passo 1.4. |
| "O Firestore negou o acesso" | Publique as regras. Passo 1.5. |
| "O banco Firestore ainda não foi criado" | Passo 1.5. |
| Crashlytics vazio | Reabra o app depois do crash e aguarde. |
| App fechou no meio da partida | Abra de novo e entre com o mesmo código. |
