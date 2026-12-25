# EletroDimensiona MS

Aplicativo em Flutter para Android e navegador local da **MS Elétrica & Tech**. Reúne o dimensionamento preliminar de circuitos, a montagem visual do quadro de distribuição, a conferência de Wallbox e os orçamentos em PDF.

**Versão 1.10.0 de teste** · Idioma português do Brasil · Valores em reais

[Baixar o APK de teste para Android](https://github.com/mbraga23/App-MS-Eletrica/releases/download/v1.10.0-teste/EletroDimensiona-1.10.0-teste.apk) · [Notas da versão](https://github.com/mbraga23/App-MS-Eletrica/releases/tag/v1.10.0-teste)

Abra o link pelo celular Android e confirme que o pacote se chama **EletroDimensiona MS**. Ele pode ser instalado ao lado do EletroDimensiona original. O APK funciona offline e requer Android 7 ou posterior.

## Clientes e atendimento

1. Na guia **Clientes**, toque em **Novo cliente**. Informe o nome, o status e os dados da obra. Toque em **Salvar cliente**.
2. Toque no status do cadastro para alterá-lo e consultar o histórico com data e hora. Use **Orçamento feito** quando preparar uma proposta e **Aguardando fechamento** quando estiver esperando o retorno do cliente. Também estão disponíveis **Primeiro contato**, **Visita marcada**, **Fechado**, **Serviço agendado**, **Em execução**, **Concluído** e **Não fechado**. A alteração de status é manual.
3. Busque por nome, telefone, documento, e-mail, endereço ou cidade. O filtro de status ajuda a localizar quem ainda precisa de retorno. A opção **Editar cadastro** fica no menu de três pontos de cada cliente.
4. A indicação **Em uso** identifica o cliente atual. Use os botões **Orçamento** e **Wallbox** do cadastro para abrir os documentos dele. Cada cliente tem um orçamento editável e uma ficha de recarga.
5. A **Nota interna** e o histórico ficam fora dos PDFs. As observações sobre o cliente ou a obra aparecem na proposta comercial.

| Clientes | Alterar status | Orçamento manual | Vistoria |
| --- | --- | --- | --- |
| ![Atendimentos](docs/clientes.png) | ![Histórico](docs/status.png) | ![Exemplo de orçamento](docs/proposta.png) | ![Wallbox](docs/wallbox.png) |

## Orçamentos em PDF

O orçamento novo começa vazio. Nenhum item é adicionado pelo dimensionador, quadro de distribuição, catálogo ou vistoria. Toque em **Adicionar item** para informar descrição, unidade, quantidade, preço unitário e observação. Use **Adicionar outro item** para continuar. Quantidades aceitam até três casas decimais e os valores monetários aceitam até duas. Um preço em branco ou zero fica pendente e o PDF destaca o total parcial.

Em **Dados do orçamento**, revise o título, os contatos, a validade e as condições. Selecione **Exportar PDF** para salvar ou compartilhar a proposta. **Apagar itens** pede confirmação e mantém o cadastro e a vistoria.

## Ferramentas técnicas

- **Dimensionador** tem um exemplo residencial inicial. Revise as cargas antes de usar. A lista técnica é independente do orçamento. Ao mudar a rede ou as fases, corrija os circuitos com tensões incompatíveis antes de recalcular.
- **QDC** permite mover os componentes, traçar fios, ajustar origem e destino e informar a metragem.
- **Wallbox** fica na barra de guias. Registre a identificação, alimentação, parâmetros do cabo e situação de cada verificação. Use **Exportar vistoria em PDF** para gerar a ficha técnica separada da proposta.
- **Guia 25** reúne situações para consulta. O menu superior contém a apostila e as verificações.

| Dimensionamento | Montagem do QDC | Orçamento novo |
| --- | --- | --- |
| ![Dimensionador](docs/inicio.png) | ![Montador de QDC](docs/qdc.png) | ![Orçamento vazio](docs/vazio.png) |

## Armazenamento local

Aguarde o indicador **Salvo** antes de fechar. Clientes, status, orçamentos e vistorias são gravados no próprio dispositivo usando `flutter_secure_storage`. O dimensionamento e o desenho do QDC são ferramentas da sessão e não são arquivados por cliente. O rascunho sem cliente é independente. Ao criar um cliente com esse rascunho ativo, os itens e a vistoria são vinculados ao novo cadastro.

O armazenamento do APK e o do navegador são separados. Não há sincronização ou cópia na nuvem. No navegador, use o mesmo perfil e o mesmo endereço local. Evite editar em duas abas. Desinstalar o aplicativo ou limpar os dados do navegador pode apagar os registros. Exporte os PDFs que precisa conservar, inclusive antes de modificar uma proposta já entregue.

O APK 1.10.0 usa o mesmo identificador e a mesma assinatura de teste da versão MS 1.9.0. Exporte documentos ainda abertos na versão 1.9.0 antes de atualizar, pois aquela versão guardava os dados apenas na sessão. O EletroDimensiona original continua separado.

## Executar no computador

Ambiente testado com Flutter 3.44.4, Dart 3.12.2 e Node.js 24. Para compilar o aplicativo Android, instale também o SDK Android e o JDK compatível com o Gradle do projeto.

```sh
git clone https://github.com/mbraga23/App-MS-Eletrica.git
cd App-MS-Eletrica
flutter pub get
flutter build web --release --no-web-resources-cdn
node servidor.mjs
```

Abra [o app local](http://127.0.0.1:4179/). No Windows, também é possível abrir **Abrir EletroDimensiona.cmd**. O atalho compila a versão web se ela ainda não existir. Depois de alterar o código, execute a compilação novamente.

O servidor atende apenas ao computador local. A compilação inicial pode baixar dependências. Depois dela, o servidor entrega os arquivos, as fontes e o mecanismo de renderização da própria máquina. A consulta de referências externas exige internet.

## Android

```sh
flutter pub get
flutter build apk --release
```

O arquivo é gerado em `build/app/outputs/flutter-apk/app-release.apk`. O projeto usa a assinatura de desenvolvimento para testes. Para distribuir uma versão de produção, configure a assinatura de distribuição e mantenha as chaves fora do repositório.

Em pastas do Windows que contêm o caractere `&`, os scripts do Gradle podem interpretar parte do caminho como um comando. Nesse caso, use o PowerShell.

```powershell
.\tool\android.ps1
```

O script compila em uma pasta temporária e copia o APK para `output/EletroDimensiona-1.10.0-teste.apk`. A saída mostra o diretório temporário utilizado.

## Verificação

```sh
flutter analyze
flutter test
```

Os testes incluem edição de circuitos, proteção, capacidade dos trilhos, desenho e conexão de fios, dados do cliente, separação dos rascunhos, persistência de clientes, histórico de status, valores decimais, paginação dos PDFs, campos inválidos e navegação entre a vistoria e a proposta. Os documentos sintéticos gerados pelos testes ficam em `output/pdf/`.

## Escopo técnico

O dimensionamento e a ficha de recarga servem para **triagem e registro**. A montagem do QDC é ilustrativa. Os resultados exigem conferência do responsável técnico antes da execução. A ficha não autoriza energização.

Na tela de Wallbox, o cálculo considera potência ativa de entrada, fator de potência de deslocamento e alimentação em corrente alternada. No caso trifásico, considera carga equilibrada. A comparação usa a maior corrente entre a estimativa e a corrente de placa informada. A queda cobre somente o trecho lançado. Os limites do projeto, fatores de correção e parâmetros do condutor devem corresponder ao equipamento e ao método reais.

As verificações de corrente são parciais. O responsável deve confirmar, entre outros aspectos, proteção diferencial, aterramento, curto-circuito, atuação e seletividade, requisitos do fabricante e exigências aplicáveis da distribuidora e dos órgãos locais. Consulte a edição vigente das normas pertinentes no [catálogo ABNT](https://www.abntcatalogo.com.br/) e as [normas de conexão da Cemig](https://www.cemig.com.br/normas-tecnicas/normas-tecnicas-de-conexao/).

O guia de instalações elétricas da Schneider Electric descreve [recarga de veículos](https://www.electrical-installation.org/enwiki/EV_charging_-_electrical_installation_design), [coordenação de proteção](https://www.electrical-installation.org/enwiki/Practical_values_for_a_protective_scheme) e [queda de tensão](https://www.electrical-installation.org/enwiki/Calculation_of_voltage_drop_in_steady_load_conditions).

## Estrutura

| Caminho | Finalidade |
| --- | --- |
| `lib/main.dart` | Navegação e dimensionamento |
| `lib/qdc/` | Editor visual, peças, fios e trilhos |
| `lib/wallbox/` | Entradas, verificações e ficha de campo |
| `lib/client/`, `lib/budget/` | Cadastro local, histórico, itens manuais e proposta |
| `lib/export/` | Fontes incorporadas e saída dos PDFs |
| `lib/guide/` | Guia de consulta |
| `test/` | Testes automatizados |

As fontes Roboto são distribuídas com a [licença incluída](fonts/roboto_license.txt). Os documentos de atendimento, chaves, configurações locais, caches e arquivos de compilação ficam fora do controle de versão.


A versão web inclui [Noto Sans](web/fallback/notosans/OFL.txt) e [Noto Sans Symbols](web/fallback/notosanssymbols/OFL.txt) para exibir caracteres adicionais sem buscar fontes da internet.
