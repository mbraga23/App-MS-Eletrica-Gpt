enum GuideScene {
  overload,
  shortCircuit,
  hotTerminal,
  oversized,
  hotSocket,
  adapters,
  extension,
  voltageDrop,
  splice,
  damagedCable,
  looseNeutral,
  ledGlow,
  switchedNeutral,
  deadSocket,
  wrongVoltage,
  applianceShock,
  missingEarth,
  neutralEarth,
  crossedNeutral,
  wetCircuit,
  drTest,
  shower,
  motor,
  surge,
  unlabelled,
}

class GuideSource {
  const GuideSource(this.title, this.url);
  final String title, url;
}

class HomeCase {
  const HomeCase({
    required this.id,
    required this.title,
    required this.category,
    required this.urgency,
    required this.scene,
    required this.focus,
    required this.symptom,
    required this.explanation,
    required this.causes,
    required this.observe,
    required this.professional,
    required this.avoid,
    required this.sources,
  });
  final int id;
  final String title,
      category,
      urgency,
      focus,
      symptom,
      explanation,
      observe,
      professional,
      avoid;
  final GuideScene scene;
  final List<String> causes, sources;
  String get searchable => [
    title,
    category,
    symptom,
    explanation,
    ...causes,
  ].join(' ').toLowerCase();
}

const guideSources = <String, GuideSource>{
  "mme": GuideSource(
    "Ministério de Minas e Energia — segurança em casa",
    "https://www.gov.br/mme/pt-br/assuntos/noticias/saiba-como-evitar-acidentes-eletricos-dentro-de-casa",
  ),
  "esfi": GuideSource(
    "ESFI — sinais de risco na instalação residencial",
    "https://www.esfi.org/home-safety",
  ),
  "inmetro": GuideSource(
    "Inmetro — função do terceiro pino",
    "https://www.gov.br/inmetro/pt-br/acesso-a-informacao/perguntas-frequentes/avaliacao-da-conformidade/plugues-e-tomadas/porque-foi-criado-o-padrao-brasileiro-de-plugues-e-tomadas-tomada-de-3-pinos",
  ),
  "earth": GuideSource(
    "Schneider Electric — condutor de proteção e separação N/PE",
    "https://www.electrical-installation.org/enwiki/Connection_and_choice_for_protective_earthing_conductor",
  ),
  "rcd": GuideSource(
    "Schneider Electric — correntes de fuga e perturbações de DR",
    "https://www.electrical-installation.org/enwiki/Sensitivity_of_RCDs_to_disturbances",
  ),
  "spd": GuideSource(
    "Schneider Electric — especificação de DPS",
    "https://www.se.com/br/pt/faqs/FA299168/",
  ),
  "spdStatus": GuideSource(
    "Schneider Electric — exemplo de indicador de estado de DPS (consultar o modelo real)",
    "https://productinfo.se.com/galaxypw/990-91407_mstr-galaxy-pw-2nd-gen-operation/Portuguese%20Brazilian/990-91407%20Galaxy%20PW%202nd%20Gen%20Operation_pt-BR_0001014142.xml/%24/StatusButtonontheSPDs_pt-BR_0001014136",
  ),
  "led": GuideSource(
    "Signify/Philips — compatibilidade entre lâmpadas e dimmers",
    "https://www.assets.signify.com/is/content/PhilipsConsumer/Campaigns/CL20140401_001/CL20140401_LI/lighting-dimmer-compatibility-list_li__en_2016_01.pdf",
  ),
  "conductors": GuideSource(
    "Schneider Electric — dimensionamento e proteção de condutores",
    "https://www.electrical-installation.org/enwiki/Sizing_and_protection_of_conductors",
  ),
  "voltage": GuideSource(
    "Schneider Electric — queda de tensão",
    "https://www.electrical-installation.org/enwiki/Determination_of_voltage_drop",
  ),
  "neutral": GuideSource(
    "Schneider Electric — proteção e seccionamento do neutro",
    "https://www.electrical-installation.org/enwiki/Protection_of_the_neutral_conductor",
  ),
  "isolation": GuideSource(
    "Ministério do Trabalho — segurança em instalações elétricas (NR-10)",
    "https://www.gov.br/trabalho-e-emprego/pt-br/acesso-a-informacao/participacao-social/conselhos-e-orgaos-colegiados/comissao-tripartite-partitaria-permanente/normas-regulamentadora/normas-regulamentadoras-vigentes/norma-regulamentadora-no-10-nr-10",
  ),
  "extension": GuideSource(
    "ESFI — uso seguro de extensões",
    "https://www.esfi.org/extension-cord-safety-tips/",
  ),
};

const homeCases = <HomeCase>[
  HomeCase(
    id: 1,
    title: "Sobrecarga: várias cargas no mesmo circuito",
    category: "Proteções",
    urgency: "Atenção",
    scene: GuideScene.overload,
    focus: "CORRENTE SOMADA",
    symptom:
        "O disjuntor cai alguns minutos depois de ligar equipamentos juntos, como forno elétrico e chaleira. Separadamente, eles podem funcionar sem apresentar o mesmo sintoma.",
    explanation:
        "A soma das correntes pode superar o que o circuito suporta. A proteção térmica leva tempo para atuar; isso é diferente de um curto, embora só o tempo de desarme não confirme a causa.",
    causes: [
      "Uso simultâneo acima do previsto no projeto.",
      "Equipamento potente acrescentado a um circuito de tomadas gerais.",
      "Conexão aquecendo ou proteção defeituosa produzindo sintoma parecido.",
    ],
    observe:
        "Anote quais aparelhos estavam ligados e se houve cheiro, ruído ou escurecimento. Não reproduza a sobrecarga para testar.",
    professional:
        "O profissional compara cargas, condutores, método de instalação e proteção; pode redistribuir cargas ou projetar circuitos dedicados.",
    avoid: "Não troque o disjuntor por um maior só para parar os desarmes.",
    sources: ["esfi"],
  ),
  HomeCase(
    id: 2,
    title: "Curto-circuito: desarme imediato",
    category: "Proteções",
    urgency: "Urgente",
    scene: GuideScene.shortCircuit,
    focus: "FALHA DE ISOLAÇÃO",
    symptom:
        "O disjuntor desliga imediatamente quando se tenta ligar um circuito ou conectar um equipamento. Pode haver um estalo; nem sempre há marcas externas.",
    explanation:
        "Uma ligação acidental entre condutores de potenciais diferentes pode produzir corrente muito alta. A proteção pode atuar rapidamente, mas corrente de partida e defeito no próprio dispositivo também precisam ser diferenciados.",
    causes: [
      "Isolamento cortado por parafuso, esmagamento ou envelhecimento.",
      "Fios soltos tocando em outro borne ou em parte metálica.",
      "Falha interna de um aparelho conectado.",
    ],
    observe:
        "Mantenha o circuito desligado e registre em que situação a falha apareceu, especialmente após obra ou troca de equipamento.",
    professional:
        "O eletricista isola trechos, verifica conexões e realiza ensaios de isolação com procedimentos e instrumentos adequados.",
    avoid: "Não insista em rearmar e não substitua proteção por ponte ou fio.",
    sources: ["esfi", "mme"],
  ),
  HomeCase(
    id: 3,
    title: "Borne frouxo e aquecimento no disjuntor",
    category: "Conexões",
    urgency: "Urgente",
    scene: GuideScene.hotTerminal,
    focus: "PONTO DE MAU CONTATO",
    symptom:
        "Há cheiro de aquecimento no quadro, mudança de cor perto de um borne ou funcionamento intermitente de um circuito. O disjuntor pode continuar ligado.",
    explanation:
        "Um contato deficiente cria resistência localizada. O calor se concentra na conexão e pode degradar o isolamento mesmo sem corrente suficiente para provocar o desarme por sobrecarga.",
    causes: [
      "Aperto fora do procedimento do fabricante.",
      "Condutor mal inserido ou terminal inadequado.",
      "Peça danificada, oxidada ou incompatível com o cabo.",
    ],
    observe:
        "Observe de fora, sem abrir o quadro nem encostar para verificar temperatura. Se houver fumaça ou crepitação, afaste-se.",
    professional:
        "O profissional desenergiza com segurança, inspeciona o conjunto e substitui partes danificadas; não basta reapertar material carbonizado.",
    avoid:
        "Não aperte bornes energizados e não cubra marcas de calor com fita.",
    sources: ["esfi"],
  ),
  HomeCase(
    id: 4,
    title: "Disjuntor maior do que o circuito permite",
    category: "Proteções",
    urgency: "Atenção",
    scene: GuideScene.oversized,
    focus: "PROTEÇÃO INCOMPATÍVEL",
    symptom:
        "O cabo ou a tomada aquece, mas o disjuntor não desarma. Às vezes a instalação teve a proteção aumentada após reclamações de queda frequente.",
    explanation:
        "O disjuntor precisa coordenar com o condutor e as condições de instalação. Um valor nominal elevado pode permitir aquecimento excessivo antes da atuação; o número na alavanca não define sozinho a capacidade do circuito.",
    causes: [
      "Troca por corrente maior sem revisão dos cabos.",
      "Mudança no uso do circuito sem atualizar o projeto.",
      "Escolha baseada apenas na potência de um equipamento.",
    ],
    observe:
        "Registre alterações anteriores e os dados dos aparelhos. Aquecimento não deve ser aceito como normal porque a proteção permaneceu ligada.",
    professional:
        "O profissional verifica corrente de projeto, capacidade corrigida do condutor, queda de tensão, curto-circuito e características da proteção.",
    avoid:
        "Não escolha o disjuntor apenas por comparação com o instalado na casa vizinha.",
    sources: ["esfi", "conductors"],
  ),
  HomeCase(
    id: 5,
    title: "Tomada ou plugue escurecido",
    category: "Tomadas",
    urgency: "Urgente",
    scene: GuideScene.hotSocket,
    focus: "CONTATO AQUECIDO",
    symptom:
        "A face da tomada ficou amarelada ou preta, há cheiro de plástico ou o plugue parece frouxo. O equipamento ainda pode funcionar.",
    explanation:
        "O aquecimento pode vir de mau contato nos pinos ou de corrente incompatível com o conjunto. Depois de deformado, o contato tende a piorar e não se recupera apenas com limpeza.",
    causes: [
      "Tomada desgastada que não prende o plugue corretamente.",
      "Conjunto de tomada, plugue ou adaptador inadequado à carga.",
      "Conexão traseira deficiente, que exige inspeção desenergizada.",
    ],
    observe:
        "Interrompa o uso. Não toque na parte aquecida, não puxe o cabo e não tente retirar um plugue derretido à força.",
    professional:
        "O profissional verifica circuito, tomada e plugue, substitui as partes danificadas e confirma a compatibilidade dos componentes.",
    avoid:
        "Não reutilize peça derretida nem limpe carbonização para voltar a usar.",
    sources: ["esfi", "inmetro"],
  ),
  HomeCase(
    id: 6,
    title: "Benjamins e adaptadores em cascata",
    category: "Tomadas",
    urgency: "Atenção",
    scene: GuideScene.adapters,
    focus: "MAIS SAÍDAS ≠ MAIS CAPACIDADE",
    symptom:
        "Uma única tomada alimenta vários aparelhos através de adaptadores sobrepostos. O conjunto pesa na parede ou esquenta durante o uso.",
    explanation:
        "Acrescentar saídas não aumenta a capacidade da tomada nem do circuito. Cada contato adicional também pode se tornar um ponto de mau contato, principalmente quando o conjunto fica frouxo.",
    causes: [
      "Falta de pontos suficientes para o uso atual do ambiente.",
      "Equipamentos de aquecimento concentrados na mesma tomada.",
      "Adaptadores sem compatibilidade mecânica ou elétrica.",
    ],
    observe:
        "Liste os equipamentos e planeje a reorganização sem manter o conjunto sobrecarregado. Observe danos apenas externamente.",
    professional:
        "O eletricista avalia a criação de pontos e circuitos adequados, e o usuário deve respeitar os limites indicados nos acessórios.",
    avoid:
        "Não conecte adaptador em adaptador e não elimine o pino de proteção para encaixar.",
    sources: ["mme", "esfi"],
  ),
  HomeCase(
    id: 7,
    title: "Extensão enrolada ou usada como instalação fixa",
    category: "Tomadas",
    urgency: "Atenção",
    scene: GuideScene.extension,
    focus: "CALOR NO CABO",
    symptom:
        "A extensão esquenta, passa sob tapete ou permanece enrolada alimentando uma carga importante. Ela virou solução permanente para um cômodo.",
    explanation:
        "Cabos agrupados ou cobertos dissipam pior o calor. A capacidade de certos carretéis depende de estarem desenrolados, conforme a etiqueta; extensão não substitui planejamento da instalação.",
    causes: [
      "Uso acima do limite do acessório.",
      "Cabo comprimido, coberto ou enrolado sem seguir as instruções.",
      "Emendas improvisadas e conectores desgastados.",
    ],
    observe:
        "Pare o uso de extensão danificada ou aquecida. Consulte a etiqueta sem tocar em partes suspeitas de estar quentes.",
    professional:
        "O profissional avalia pontos permanentes e a adequação do circuito. Para uso temporário, o acessório deve seguir as instruções do fabricante.",
    avoid:
        "Não esconda aquecimento sob tapete e não use fita como reparo estrutural do cabo.",
    sources: ["mme", "extension"],
  ),
  HomeCase(
    id: 8,
    title: "Cabo ou percurso inadequado: queda de tensão",
    category: "Cabos",
    urgency: "Atenção",
    scene: GuideScene.voltageDrop,
    focus: "PERDA NO PERCURSO",
    symptom:
        "As luzes diminuem ao ligar uma carga, um motor tem dificuldade para partir ou o equipamento funciona mal longe do quadro.",
    explanation:
        "Condutores apresentam resistência e a queda de tensão aumenta com corrente e percurso. Mau contato e problemas na alimentação também podem causar a mesma impressão; escolher cabo só pela corrente não resolve toda situação.",
    causes: [
      "Percurso longo sem avaliação da queda de tensão.",
      "Seção ou condições de instalação incompatíveis com a carga.",
      "Emendas ou conexões com resistência elevada.",
    ],
    observe:
        "Anote onde o efeito ocorre e quais equipamentos estavam em funcionamento. Não force motor que apresenta partida difícil.",
    professional:
        "O profissional compara tensões, corrente, comprimento e conexões, dimensiona o circuito completo e verifica a alimentação.",
    avoid: "Não conclua que basta aumentar o disjuntor ou trocar uma lâmpada.",
    sources: ["conductors", "voltage"],
  ),
  HomeCase(
    id: 9,
    title: "Emenda inadequada dentro de caixa",
    category: "Conexões",
    urgency: "Urgente",
    scene: GuideScene.splice,
    focus: "EMENDA SOB A FITA",
    symptom:
        "Um trecho perde energia intermitentemente, a caixa apresenta cheiro ou a falha surgiu depois de ampliar o circuito.",
    explanation:
        "Uma emenda precisa manter contato elétrico e proteção mecânica compatíveis com os condutores. Fita isolante não compensa contato ruim, material incompatível ou conector usado fora da especificação.",
    causes: [
      "Conector inadequado à seção ou ao tipo de condutor.",
      "Fio inserido parcialmente ou cobre danificado.",
      "Emenda escondida fora de caixa apropriada e acessível.",
    ],
    observe:
        "Não abra a caixa energizada. Relate intervenções anteriores e a região onde apareceu cheiro ou falha.",
    professional:
        "O profissional inspeciona desenergizado, verifica a compatibilidade do conector e refaz a conexão em local apropriado, substituindo danos.",
    avoid: "Não apenas acrescente fita sobre uma emenda que aquece.",
    sources: ["mme", "esfi"],
  ),
  HomeCase(
    id: 10,
    title: "Isolamento ressecado, cortado ou esmagado",
    category: "Cabos",
    urgency: "Urgente",
    scene: GuideScene.damagedCable,
    focus: "COBRE EXPOSTO",
    symptom:
        "O cabo de um aparelho tem rachaduras, marcas de esmagamento ou cobre aparente. Em instalações antigas, a capa pode esfarelar quando manuseada.",
    explanation:
        "A isolação impede contato com partes condutoras e separa circuitos. Danos podem provocar choque, fuga ou curto, mesmo quando o aparelho continua funcionando.",
    causes: [
      "Envelhecimento por calor, tempo ou exposição inadequada.",
      "Cabo preso em porta, móvel ou quina.",
      "Dano por roedores, obra ou uso mecânico impróprio.",
    ],
    observe:
        "Afaste pessoas e interrompa o uso. Se houver risco ao acessar o plugue, não o manuseie; solicite ajuda.",
    professional:
        "O profissional substitui o trecho ou cordão apropriado, identifica a origem do dano e verifica se outros componentes foram afetados.",
    avoid:
        "Não deixe cobre exposto e não improvise reparo permanente com fita.",
    sources: ["mme"],
  ),
  HomeCase(
    id: 11,
    title: "Luzes variando muito: suspeita de neutro defeituoso",
    category: "Iluminação",
    urgency: "Urgente",
    scene: GuideScene.looseNeutral,
    focus: "NEUTRO INTERROMPIDO?",
    symptom:
        "Algumas lâmpadas ficam muito fortes enquanto outras enfraquecem, especialmente quando aparelhos ligam. O efeito pode atingir vários circuitos.",
    explanation:
        "Em certas alimentações com neutro compartilhado, sua interrupção ou mau contato pode desequilibrar as tensões das cargas. Há também outras causas de oscilação; o sintoma exige atenção e não confirma sozinho o defeito.",
    causes: [
      "Neutro com conexão deficiente na instalação.",
      "Problema no ramal ou na rede de fornecimento.",
      "Outras conexões ou condições da alimentação comprometidas.",
    ],
    observe:
        "Não continue testando aparelhos. Com segurança, mantenha as cargas desligadas e informe se o problema também ocorre nos vizinhos.",
    professional:
        "O eletricista e, quando aplicável, a distribuidora verificam a origem da alimentação e o neutro, com procedimentos apropriados.",
    avoid:
        "Não faça ponte de neutro com terra para tentar estabilizar a tensão.",
    sources: ["neutral", "esfi"],
  ),
  HomeCase(
    id: 12,
    title: "LED pisca ou fica fraco com o comando desligado",
    category: "Iluminação",
    urgency: "Verificar",
    scene: GuideScene.ledGlow,
    focus: "CORRENTE RESIDUAL",
    symptom:
        "A lâmpada LED dá pequenos flashes ou mantém um brilho fraco mesmo com o comando desligado. Pode ter começado após trocar lâmpada, dimmer ou interruptor.",
    explanation:
        "Drivers LED podem reagir a pequenas correntes de comandos eletrônicos e à combinação com dimmers. Ligações inadequadas também precisam ser descartadas; brilho fraco não prova fuga perigosa nem prova ausência de tensão.",
    causes: [
      "Lâmpada e dimmer incompatíveis.",
      "Comando eletrônico com características incompatíveis com a carga.",
      "Ligação ou isolação do circuito que precisa de avaliação.",
    ],
    observe:
        "Registre os modelos da lâmpada e do comando. Desligar a luz no interruptor não torna seguro tocar na fiação.",
    professional:
        "O profissional confere a combinação nos dados do fabricante e avalia a ligação antes de especificar qualquer correção.",
    avoid: "Não coloque resistor ou capacitor improvisado dentro da caixa.",
    sources: ["led"],
  ),
  HomeCase(
    id: 13,
    title: "Interruptor desligando apenas o neutro",
    category: "Iluminação",
    urgency: "Atenção",
    scene: GuideScene.switchedNeutral,
    focus: "APAGADO NÃO É DESENERGIZADO",
    symptom:
        "A lâmpada apaga normalmente, mas uma inspeção profissional identifica partes do circuito ainda ligadas à fase após o comando.",
    explanation:
        "Apagar uma lâmpada não equivale a isolar o circuito. Um comando colocado de forma indevida pode interromper o neutro e deixar a fase chegando à luminária, aumentando o risco durante manutenção.",
    causes: [
      "Troca de condutores na instalação do interruptor.",
      "Identificação por cor sem confirmação da função real.",
      "Alteração do circuito sem conferir o esquema.",
    ],
    observe:
        "Não use o estado apagado da lâmpada como autorização para desmontar luminárias. Anote a ocorrência para revisão.",
    professional:
        "O profissional identifica a função dos condutores, corrige a disposição do comando conforme o projeto e comprova a desenergização antes de intervir.",
    avoid: "Não teste presença de tensão tocando nos fios ou usando o corpo.",
    sources: ["isolation", "mme"],
  ),
  HomeCase(
    id: 14,
    title: "Uma tomada ou um cômodo ficou sem energia",
    category: "Tomadas",
    urgency: "Verificar",
    scene: GuideScene.deadSocket,
    focus: "TRECHO INTERROMPIDO",
    symptom:
        "Uma tomada parou, mas o restante da casa funciona. Às vezes vários pontos próximos deixam de funcionar juntos, sem desarme aparente.",
    explanation:
        "Pode haver proteção desligada, conexão interrompida ou defeito no aparelho. A ausência de funcionamento não garante ausência de tensão: um condutor pode continuar energizado.",
    causes: [
      "Disjuntor ou DR do grupo desligado.",
      "Mau contato em caixa ou ponto que alimenta outros.",
      "Problema no próprio aparelho ou no seu cordão.",
    ],
    observe:
        "Observe quais pontos foram afetados e a identificação das proteções, sem abrir tampas. Se houver cheiro ou aquecimento, interrompa o uso.",
    professional:
        "O profissional identifica o circuito e verifica continuidade, conexões e tensões com método adequado, evitando energizar pontos desconhecidos.",
    avoid:
        "Não leve energia de outra tomada por ligação improvisada para contornar a falha.",
    sources: ["esfi", "mme"],
  ),
  HomeCase(
    id: 15,
    title: "Equipamento ligado em tensão incompatível",
    category: "Tomadas",
    urgency: "Urgente",
    scene: GuideScene.wrongVoltage,
    focus: "127 V / 220 V",
    symptom:
        "Um aparelho parou, esquentou anormalmente ou apresentou cheiro logo após ser conectado em outro cômodo ou imóvel.",
    explanation:
        "A tensão de alimentação deve corresponder à especificação do aparelho. Alguns são bivolt, outros exigem seleção ou uma tensão fixa; a aparência da tomada não identifica a tensão disponível.",
    causes: [
      "Confiança na cor ou no formato da tomada.",
      "Etiqueta ou seletor do equipamento não conferidos.",
      "Ponto alterado sem atualização da identificação.",
    ],
    observe:
        "Interrompa o uso e leia a etiqueta somente em condição segura. Não tente novamente para ver se o aparelho volta a funcionar.",
    professional:
        "O profissional confirma a tensão e a identificação do ponto; a assistência técnica avalia possível dano no equipamento.",
    avoid: "Não use adaptador de plugue como se ele também convertesse tensão.",
    sources: ["inmetro", "mme"],
  ),
  HomeCase(
    id: 16,
    title: "Choque ou formigamento na carcaça",
    category: "Aterramento / DR",
    urgency: "Urgente",
    scene: GuideScene.applianceShock,
    focus: "CARCAÇA COM RISCO",
    symptom:
        "A pessoa sente choque ou formigamento ao tocar em máquina de lavar, geladeira ou outro equipamento. O efeito pode ser mais perceptível com umidade.",
    explanation:
        "Uma falha de isolação pode colocar partes metálicas em potencial perigoso. A continuidade da proteção e a atuação do DR precisam ser avaliadas; sentir pouco não significa risco pequeno.",
    causes: [
      "Isolação comprometida dentro do aparelho.",
      "Condutor de proteção ausente ou interrompido.",
      "Conexões inadequadas envolvendo neutro e proteção.",
    ],
    observe:
        "Pare de usar e mantenha outras pessoas afastadas. Não repita o toque e não tente resolver usando calçado como proteção.",
    professional:
        "O profissional avalia o equipamento, o PE e o DR. Se houve vítima ou perigo imediato, acione o serviço de emergência.",
    avoid:
        "Não retire o pino de terra nem faça ligação improvisada na carcaça.",
    sources: ["mme", "inmetro"],
  ),
  HomeCase(
    id: 17,
    title: "Tomada de três pinos sem terra funcional",
    category: "Aterramento / DR",
    urgency: "Atenção",
    scene: GuideScene.missingEarth,
    focus: "3 PINOS NÃO PROVAM PE",
    symptom:
        "A tomada tem três furos e parece moderna, mas a instalação não tem comprovação da continuidade do condutor de proteção.",
    explanation:
        "O formato com terceiro contato oferece a possibilidade de conexão ao PE; não cria aterramento sozinho. A função de proteção depende do sistema completo e das conexões reais.",
    causes: [
      "Troca apenas da face da tomada em uma instalação antiga.",
      "PE interrompido ou nunca conectado.",
      "Pino de proteção retirado do equipamento.",
    ],
    observe:
        "Solicite verificação documental e técnica. Não presuma segurança pela aparência da tomada ou pela cor de um fio.",
    professional:
        "O profissional verifica continuidade da proteção, equipotencialização e condições do aterramento conforme o esquema da instalação.",
    avoid: "Não ligue o terceiro contato ao neutro dentro da tomada.",
    sources: ["inmetro", "earth"],
  ),
  HomeCase(
    id: 18,
    title: "Neutro e terra unidos onde deveriam ficar separados",
    category: "Aterramento / DR",
    urgency: "Atenção",
    scene: GuideScene.neutralEarth,
    focus: "PONTE N–PE INDEVIDA",
    symptom:
        "Uma revisão encontra uma ponte entre N e PE em tomada ou quadro a jusante da separação. Podem ocorrer desarmes de DR ou correntes em caminhos de proteção.",
    explanation:
        "Neutro e proteção têm funções diferentes. No TN-S permanecem separados; depois de separar um PEN em N e PE, não se deve reuni-los novamente a jusante.",
    causes: [
      "Tentativa de criar terra usando o neutro.",
      "Confusão entre barramentos durante manutenção.",
      "Alteração sem identificar o esquema de aterramento.",
    ],
    observe:
        "Registre o achado sem mexer nos condutores. Uma fotografia ou ilustração não determina se o ponto de ligação é admissível.",
    professional:
        "O profissional identifica o esquema e o ponto de separação, verifica os percursos e corrige as conexões conforme o projeto.",
    avoid: "Não copie uma ponte vista em vídeo sem analisar toda a instalação.",
    sources: ["earth"],
  ),
  HomeCase(
    id: 19,
    title: "Neutros misturados entre grupos de DR",
    category: "Aterramento / DR",
    urgency: "Atenção",
    scene: GuideScene.crossedNeutral,
    focus: "RETORNO FORA DO GRUPO",
    symptom:
        "O DR desarma quando se liga uma carga de outro grupo ou a falha começou após uma alteração no quadro.",
    explanation:
        "O dispositivo compara as correntes nos condutores ativos que o atravessam. Um retorno por outro grupo pode criar desequilíbrio e desarme mesmo que o consumo do aparelho pareça normal.",
    causes: [
      "Neutro de um circuito conectado ao barramento de outro DR.",
      "Compartilhamento indevido de neutro entre circuitos.",
      "Ligação N–PE ou fuga real com sintomas semelhantes.",
    ],
    observe:
        "Anote que carga dispara qual proteção e quando houve alteração. Não contorne o DR para continuar usando.",
    professional:
        "O eletricista rastreia fase e neutro de cada circuito, confere agrupamentos e testa a isolação antes de corrigir a distribuição.",
    avoid:
        "Não una barramentos de neutro separados para tentar evitar o desarme.",
    sources: ["rcd", "earth"],
  ),
  HomeCase(
    id: 20,
    title: "DR desarma com chuva ou umidade",
    category: "Aterramento / DR",
    urgency: "Urgente",
    scene: GuideScene.wetCircuit,
    focus: "UMIDADE + ISOLAÇÃO",
    symptom:
        "Em dias chuvosos ou após lavar uma área, um DR desliga circuitos externos, iluminação de jardim ou equipamentos.",
    explanation:
        "A umidade pode favorecer corrente por caminhos não previstos quando há vedação ou isolação comprometida. Também pode haver soma de pequenas fugas de várias cargas.",
    causes: [
      "Água em caixa, luminária, tomada ou conexão externa.",
      "Equipamento com isolação degradada.",
      "Condensação ou vedação incompatível com o ambiente.",
    ],
    observe:
        "Não toque em equipamento molhado e não abra caixas para secar enquanto energizadas. Mantenha o trecho suspeito sem uso.",
    professional:
        "O profissional localiza a origem da fuga, avalia proteção ambiental e isolação e substitui partes comprometidas, preservando o DR.",
    avoid:
        "Não trave a alavanca do DR e não elimine a proteção para enfrentar dias de chuva.",
    sources: ["rcd", "mme"],
  ),
  HomeCase(
    id: 21,
    title: "DR não atua no botão de teste",
    category: "Aterramento / DR",
    urgency: "Urgente",
    scene: GuideScene.drTest,
    focus: "TESTE SEM RESPOSTA",
    symptom:
        "O teste previsto no manual é realizado e o dispositivo não desarma, ou o mecanismo parece não funcionar corretamente.",
    explanation:
        "O botão verifica uma função do próprio dispositivo nas condições previstas pelo fabricante. Falta de alimentação, ligação inadequada ou defeito podem impedir a resposta; um teste bem-sucedido também não certifica todo o aterramento.",
    causes: [
      "Dispositivo sem a alimentação necessária ao circuito de teste.",
      "Ligação fora da especificação do modelo.",
      "Defeito mecânico ou elétrico no DR.",
    ],
    observe:
        "Consulte o manual do modelo e solicite avaliação. Não considere o circuito protegido apenas porque há um DR instalado.",
    professional:
        "O profissional verifica instalação e condições de teste e realiza os ensaios aplicáveis; substitui dispositivo defeituoso.",
    avoid:
        "Não crie fuga com fio ou resistência improvisada para testar a proteção.",
    sources: ["rcd", "esfi"],
  ),
  HomeCase(
    id: 22,
    title: "Chuveiro desarma ou aquece a conexão",
    category: "Equipamentos",
    urgency: "Urgente",
    scene: GuideScene.shower,
    focus: "CARGA ELEVADA",
    symptom:
        "O circuito desarma durante o banho, a conexão apresenta marcas de calor ou o chuveiro foi trocado por um modelo mais potente.",
    explanation:
        "Uma carga elevada exige circuito e conexão compatíveis com os dados do fabricante e as condições reais. O aquecimento pode vir tanto de corrente excessiva quanto de mau contato.",
    causes: [
      "Troca do aparelho sem conferir potência, tensão e circuito.",
      "Seção, proteção ou conexão incompatíveis.",
      "Borne ou conector danificado.",
    ],
    observe:
        "Interrompa o uso diante de cheiro, desarme repetido ou aquecimento. Não acesse conexões com o corpo molhado.",
    professional:
        "O profissional confere placa, circuito dedicado quando requerido, condutores, proteção, conexão, PE e DR conforme projeto e manual.",
    avoid:
        "Não substitua o disjuntor por um maior nem improvise adaptadores na alimentação.",
    sources: ["mme", "conductors"],
  ),
  HomeCase(
    id: 23,
    title: "Ar-condicionado ou motor derruba as luzes na partida",
    category: "Equipamentos",
    urgency: "Atenção",
    scene: GuideScene.motor,
    focus: "PARTIDA DA CARGA",
    symptom:
        "Quando o compressor ou motor entra, as luzes enfraquecem e algum aparelho pode reiniciar. O efeito pode ser local ou em toda a residência.",
    explanation:
        "A partida de certos motores exige corrente transitória elevada. Impedância do circuito, conexões e condições da rede influenciam a variação; o tipo de equipamento e seu acionamento também importam.",
    causes: [
      "Circuito compartilhado ou percurso inadequado.",
      "Conexões deficientes na alimentação.",
      "Partida anormal ou problema do equipamento.",
    ],
    observe:
        "Anote se a variação é breve, persistente ou acompanhada de dificuldade de partida. Não continue forçando o equipamento.",
    professional:
        "O profissional compara as condições da instalação e os dados do equipamento, e pode envolver a assistência técnica ou a distribuidora.",
    avoid:
        "Não altere curva ou corrente do disjuntor sem avaliar a proteção completa.",
    sources: ["voltage", "conductors"],
  ),
  HomeCase(
    id: 24,
    title: "DPS sinaliza fim de vida ou foi mal especificado",
    category: "Proteções",
    urgency: "Atenção",
    scene: GuideScene.surge,
    focus: "INDICADOR DO DPS",
    symptom:
        "O indicador do DPS mudou para a condição de falha indicada no manual, ou houve dano em equipamento apesar da presença de DPS no quadro.",
    explanation:
        "O DPS não oferece proteção ilimitada. Sua escolha, coordenação, conexões e condição de serviço influenciam o desempenho. Cores e procedimentos devem ser conferidos no modelo, não presumidos por aparência.",
    causes: [
      "Módulo em fim de vida após atuação ou degradação.",
      "Especificação incompatível com a rede e o esquema.",
      "Conexões ou coordenação que não atendem ao projeto.",
    ],
    observe:
        "Observe o indicador apenas sem expor partes energizadas e registre o modelo. Indicador normal não elimina a necessidade de inspeção da instalação.",
    professional:
        "O profissional verifica o estado do módulo e a especificação do conjunto antes de substituir ou corrigir a instalação.",
    avoid: "Não trate DPS como substituto de DR, disjuntor ou aterramento.",
    sources: ["spd", "spdStatus"],
  ),
  HomeCase(
    id: 25,
    title: "Quadro sem identificação e alterações sem registro",
    category: "Organização",
    urgency: "Atenção",
    scene: GuideScene.unlabelled,
    focus: "QUAL CIRCUITO É ESTE?",
    symptom:
        "As etiquetas não correspondem aos cômodos, há circuitos sem nome e ninguém sabe quais proteções desligam cada equipamento.",
    explanation:
        "A falta de identificação aumenta a chance de intervir no circuito errado. Um desenho bonito não garante correspondência com a instalação; mudanças precisam ser refletidas no quadro e nos documentos.",
    causes: [
      "Ampliações sem atualização das etiquetas e do diagrama.",
      "Marcação temporária apagada ou ambígua.",
      "Mistura de condutores sem rastreamento da função.",
    ],
    observe:
        "Registre o que está conhecido e sinalize dúvidas. Não use tentativa em partes expostas para descobrir circuitos.",
    professional:
        "O profissional rastreia e identifica circuitos com procedimentos seguros, atualiza diagrama e etiquetas e verifica se há outras inadequações.",
    avoid:
        "Não confie somente na posição do disjuntor, na cor do fio ou em uma etiqueta antiga.",
    sources: ["mme", "isolation"],
  ),
];
