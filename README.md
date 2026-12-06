<div align="center">

# RITMA<span>.</span>

### *Understand your rhythm.*

Diário pessoal para acompanhar remédios de atenção (TDAH), sono, alimentação, cafeína e foco — com a **curva estimada de efeito** do remédio ao longo do dia.

[**Abrir o app →**](https://ritma-diario.netlify.app)

<img src="docs/screenshots/login-light.png" alt="Tela de login do RITMA" width="720">

</div>

---

## Sobre

O **RITMA** nasceu de uma necessidade pessoal: entender como o remédio de atenção age ao longo do dia e como sono, comida, cafeína e ciclo menstrual mudam essa experiência. Em vez de um app hospitalar, ele é um diário com cara de revista independente, que aprende com os seus registros e separa sempre o que é **evidência científica** do que é **observação pessoal**.

> ⚠️ **O RITMA não é um dispositivo médico.** Ele não diagnostica, não prescreve e não sugere mudanças de dose, horário ou pausas. As curvas são estimativas baseadas em bulas e estudos — qualquer decisão sobre o tratamento deve ser tomada com o seu médico.

## Telas

| Hoje | Curva do efeito | Calendário | RITMA LAB |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/hoje-mobile.png" width="200"> | <img src="docs/screenshots/curva-mobile.png" width="200"> | <img src="docs/screenshots/calendario-mobile.png" width="200"> | <img src="docs/screenshots/lab-mobile.png" width="200"> |

<sub>Prints com dados de exemplo.</sub>

## Funcionalidades

**Remédio e efeito**
- Curva farmacocinética estimada para Venvanse (lisdexanfetamina), Ritalina, Ritalina LA, Concerta (metilfenidato), Atentah (atomoxetina) e modafinila — cada uma com seu próprio modelo, e não a mesma curva para todos.
- Fases em faixas de horário (início, pico de concentração, maior efeito provável, declínio, fim), com nível de confiança e fonte.
- Ajuste para dose tomada em jejum ou com refeição.
- Remédios fora da lista: a curva é montada a partir dos registros "senti começar / senti passar".
- Alerta de **dose tardia**: mostra quanto do remédio ainda estaria circulando na hora de dormir antes de registrar.
- Gestão completa: trocar de remédio, alterar dose (com histórico), arquivar, registrar pausas orientadas pelo médico.

**Hábitos e autoconhecimento**
- Check-in rápido (concentração, energia, ansiedade, apetite, estresse…) e efeitos indesejados.
- Cafeína em mg com limite pessoal e horário de corte, sono, refeições, água, exercícios e remédios para dormir.
- Ciclo menstrual (opcional), com importação do Clue via app Saúde do iPhone.
- **"O RITMA percebeu"**: padrões aprendidos com os seus registros (melhor janela de foco, duração sentida × bula, sono × concentração, fase do ciclo × concentração).
- Avisos na tela inicial quando sono ou alimentação estão desregulados, com o que pode ajudar.

**Ciência**
- **RITMA LAB**: 12 categorias com o que a ciência mostra, o que ainda não está estabelecido e links para as fontes (bulas FDA/ANVISA, PubMed).
- "Sobre o remédio": efeitos mais comuns em adultos com percentuais de bula (remédio × placebo).
- Verificador de interações com remédios para dormir, classificado por nível de evidência.

**Notificações**
- Push no iPhone (app na Tela de Início, iOS 16.4+), Android e computador — chegam mesmo com o app fechado.
- Doses, fases do efeito, relatórios ao longo do dia, curiosidade científica diária e lembretes pessoais, alternados para não chegarem juntos.
- Exportação para o Calendário (.ics) como alternativa.

**Conta e privacidade**
- Login próprio (e-mail e senha) e sincronização entre celular e computadores.
- Cada usuário só acessa os próprios dados (Row Level Security no Postgres).
- Registros guardados no aparelho quando a conexão cai e enviados depois — nada se perde.
- Exportação em JSON/CSV e exclusão completa dos dados.
- Modo claro e escuro automáticos; instalável como app (PWA).

## Tecnologia

| Camada | Ferramenta |
|---|---|
| Front-end | HTML, CSS e JavaScript puros (sem framework), PWA com service worker |
| Autenticação e banco | [Supabase](https://supabase.com) (Auth + Postgres com RLS + Realtime) |
| Notificações | Web Push (VAPID) + Supabase Edge Function + `pg_cron` |
| Hospedagem | [Netlify](https://netlify.com) |
| Tipografia | Archivo + Instrument Serif |

## Estrutura

```
ritma/
├── web/                         # o app (é isto que vai para o Netlify)
│   ├── index.html               # app completo
│   ├── config.example.js        # modelo de configuração do Supabase
│   ├── sw.js                    # service worker (offline + push)
│   └── manifest.webmanifest     # instalação como app
├── supabase/
│   ├── schema.sql               # tabelas, regras de acesso e agendamento
│   └── functions/ritma-push/    # função que envia as notificações
├── docs/screenshots/
└── netlify.toml
```

## Como rodar a sua própria versão

1. **Supabase** — crie um projeto em [supabase.com](https://supabase.com). No *SQL Editor*, troque `SEU-PROJETO` e `SUA_CHAVE_ANON_PUBLICA` no final de `supabase/schema.sql` e rode o script.
2. **Notificações** — em *Edge Functions*, crie a função `ritma-push` com o conteúdo de `supabase/functions/ritma-push/index.ts`. As chaves de push são geradas pela própria função na primeira execução e guardadas numa tabela que só ela acessa.
3. **Configuração** — copie `web/config.example.js` para `web/config.js` e preencha com a URL e a chave *anon* do projeto (*Project Settings → API*). A chave *anon* é pública por natureza; a proteção dos dados vem das regras de acesso do banco.
4. **Autenticação** — em *Authentication → URL Configuration*, coloque o endereço do seu site em *Site URL*.
5. **Hospedagem** — conecte este repositório ao Netlify (a pasta publicada já está definida em `netlify.toml`) ou arraste a pasta `web/` em [app.netlify.com/drop](https://app.netlify.com/drop).

Para testar localmente: `cd web && python3 -m http.server 8000` e abra `http://localhost:8000`.

## Fontes científicas

Bulas da FDA (Vyvanse, Concerta, Ritalin LA, Strattera, Provigil), bulário da ANVISA, EFSA e FDA sobre cafeína, e artigos indexados no PubMed. Os links completos estão dentro do app, em cada conteúdo do **RITMA LAB**.

## Autoria

Desenvolvido por **Emanuelle Thesbita** · 2026

## Licença

[MIT](LICENSE)
