# EletroDimensiona MS

Aplicativo em Flutter para Android e navegador local da **MS Elétrica & Tech**. Reúne o dimensionamento preliminar de circuitos, a montagem visual do quadro de distribuição, a conferência de Wallbox e os orçamentos em PDF.

**Versão 1.9.0 de teste** · Idioma português do Brasil · Valores em reais

[Baixar o APK de teste para Android](https://github.com/mbraga23/App-MS-Eletrica/releases/download/v1.9.0-teste/EletroDimensiona-1.9.0-teste.apk) · [Notas da versão](https://github.com/mbraga23/App-MS-Eletrica/releases/tag/v1.9.0-teste)

Abra o link pelo celular Android e confirme que o pacote se chama **EletroDimensiona MS**. Ele pode ser instalado ao lado do EletroDimensiona original. O APK funciona offline e requer Android 7 ou posterior.

| Dimensionamento | Montagem do QDC | Vistoria de Wallbox | Orçamento |
| --- | --- | --- | --- |
| ![Dimensionador](docs/inicio.png) | ![Montador de QDC](docs/qdc.png) | ![Wallbox](docs/wallbox.png) | ![Proposta com preço pendente](docs/proposta.png) |

## Comece por aqui

1. Abra **Cliente** e informe os dados da obra.
2. Para uma instalação convencional, revise os circuitos de exemplo em **Dimensionador** e ajuste o desenho na aba **QDC**. O editor permite mover dispositivos, lançar fios e modificar origem, destino e metragem.
3. Para uma recarga veicular, toque em **Wallbox** no topo. Registre modelo, alimentação e dados do cabo, confira os alertas e percorra a lista de vistoria. Use **Exportar vistoria em PDF** para guardar a ficha, mesmo com pendências.
4. Toque em **Orçar instalação de Wallbox**. O serviço entra uma vez, com o preço em aberto. O modo **Só itens manuais** deixa os materiais automáticos de fora, preservando o dimensionamento e o quadro. Outros itens manuais já cadastrados permanecem na lista.
5. Em **Orçamento**, edite o serviço, inclua materiais e mão de obra e informe os preços. Em **Dados do orçamento**, revise o nome da proposta, o contato, a validade, as condições e o prazo. Use **Exportar PDF**. No Android, escolha salvar, imprimir ou compartilhar. No navegador, o PDF é baixado.
6. A aba **Guia 25** traz situações de campo para consulta. O menu superior contém a apostila e as verificações.

### Antes de entregar ao cliente

- A tela inicial traz um exemplo residencial. Remova ou substitua as cargas, o desenho e os itens de exemplo antes de usar em uma obra.
- Preços e quantidades pendentes são sinalizados. Confira se os itens automáticos do quadro e dos circuitos representam as mesmas peças antes de optar pela soma das fontes.
- O orçamento comercial e a ficha de vistoria são PDFs independentes. A ficha contém observações técnicas que podem ser internas.
- O projeto fica **em memória durante a sessão**. Exporte os PDFs antes de fechar, recarregar ou trocar de cliente. Os dados de uma sessão anterior não são recuperados. Abrir o aplicativo de novo começa um projeto de exemplo.
- A nova versão Android usa o identificador `br.com.mseletrica.eletrodimensiona.local` para funcionar ao lado da versão anterior. Os dados de outros aplicativos não são importados.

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

O script compila em uma pasta temporária e copia o APK para `output/EletroDimensiona-1.9.0-teste.apk`. A saída mostra o diretório temporário utilizado.

## Verificação

```sh
flutter analyze
flutter test
```

Os testes incluem edição de circuitos, proteção, capacidade dos trilhos, desenho e conexão de fios, dados do cliente, conciliação de materiais, valores decimais, paginação dos PDFs, campos inválidos e navegação entre a vistoria e a proposta. Os documentos sintéticos gerados pelos testes ficam em `output/pdf/`.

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
| `lib/client/`, `lib/budget/` | Cadastro, itens e proposta |
| `lib/export/` | Fontes incorporadas e saída dos PDFs |
| `lib/guide/` | Guia de consulta |
| `test/` | Testes automatizados |

As fontes Roboto são distribuídas com a [licença incluída](fonts/roboto_license.txt). Os documentos de atendimento, chaves, configurações locais, caches e arquivos de compilação ficam fora do controle de versão.


A versão web inclui [Noto Sans](web/fallback/notosans/OFL.txt) e [Noto Sans Symbols](web/fallback/notosanssymbols/OFL.txt) para exibir caracteres adicionais sem buscar fontes da internet.
