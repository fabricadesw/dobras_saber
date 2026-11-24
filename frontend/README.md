# Dobras do Saber — Frontend (Flutter Web)

Aplicação web do Dobras do Saber. Instruções completas no [README principal](../README.md).

```bash
flutter pub get
flutter run -d chrome                                     # desenvolvimento (API em http://127.0.0.1:8000)
flutter test && flutter analyze                           # testes e análise estática
flutter build web --release --dart-define=API_URL=/api    # produção (ver docs/Implantacao.md)
```

- O endereço da API fica em `lib/core/app_config.dart` e pode ser definido no build com `--dart-define=API_URL=...`.
- Organização:
  - `lib/core`: configuração, tema e layout responsivo;
  - `lib/models`: modelos de dados;
  - `lib/providers`: estado;
  - `lib/services`: chamadas à API;
  - `lib/views`: telas;
  - `test/unit` e `test/widget`: testes.
