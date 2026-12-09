extends RefCounted
# Offline pool: avoid consecutive repetition even between scene changes.
const TIPS := [
	"Use o controle esquerdo para movimentar o operador.",
	"Use a região interna do controle direito para mirar sem disparar.",
	"Empurre o controle direito até a região externa para mirar e atirar.",
	"Recarregue a arma em segurança, antes que uma horda se aproxime.",
	"Troque de arma quando precisar adaptar sua estratégia.",
	"Na campanha, use a faca para economizar munição quando for seguro.",
	"Reserve granadas para grupos de infectados e situações de emergência.",
	"Use o botão de ação para interagir com os objetivos da operação.",
	"Não espere ficar cercado para procurar uma rota de fuga.",
	"Mantenha distância dos infectados e evite becos sem saída.",
	"Observe o cenário antes de entrar em uma área desconhecida.",
	"Use os obstáculos do cenário para reduzir as rotas de aproximação.",
	"Priorize os inimigos mais próximos quando estiver sob pressão.",
	"Não persiga recompensas se isso colocar sua sobrevivência em risco.",
	"Observe sua vida e seu colete durante o combate.",
	"Gerencie sua munição: disparos desnecessários podem custar caro.",
	"Explore o arsenal para escolher seus equipamentos antes da missão.",
	"Consulte o treinamento para aproveitar os pontos do operador.",
	"Visite a oficina para conferir as melhorias disponíveis.",
	"Confira o estoque de recompensas entre as operações.",
	"Na extração, localize os sinais e planeje a rota até a saída.",
	"No resgate, proteja o sobrevivente durante a escolta.",
	"Na rede elétrica, recupere os pontos de energia sem se deixar cercar.",
	"Na missão da vacina, reúna os dados antes de retornar à entrada.",
	"Em sobrevivência, mantenha espaço para recuar entre as ondas.",
	"Na campanha, concluir a missão com boa saúde pode render mais estrelas.",
	"Na campanha, o tempo da operação também influencia suas estrelas.",
	"Se uma rota estiver bloqueada por infectados, procure outro caminho.",
	"Consulte a tela de controles no menu para rever os comandos.",
	"Antes da missão, confira sua arma inicial e seus equipamentos.",
	"Alterne granadas de fragmentação, fogo e gelo no seletor do HUD.",
	"Granadas criogênicas reduzem a velocidade dos infectados; cobertura bloqueia o efeito.",
	"Instale uma torre automática em local livre para auxiliar no combate.",
	"Torres têm munição e duração limitadas; mantenha os infectados afastados.",
	"Armaduras Hazmat resistem melhor aos projéteis corrosivos.",
	"Armaduras Bastião resistem melhor a explosões, mas reduzem a mobilidade.",
	"Calibre as resistências especiais das armaduras no arsenal.",
	"Cada habilidade consome energia; ela regenera após uma breve pausa.",
	"Desbloqueie as habilidades tática e de suporte na tela de treinamento.",
	"Use o pulso do Médico para desacelerar infectados e a concussão do Pesado para abrir espaço.",
	"Cause dano real com cada família de armas para desenvolver sua maestria.",
	"Maestrias concedem bônus permanentes e peças ao atingir novos níveis; consulte o Dossiê.",
	"Marque equipamentos favoritos para protegê-los contra reciclagem.",
	"Conclua chefes e capítulos inéditos para obter chaves de cofres selados.",
	"Marcadores azuis no radar indicam contratos opcionais de exploração.",
	"Permaneça próximo ao terminal para concluir o contrato. A extração não depende de contratos.",
	"Instalações externas mudam de posição e oferecem cobertura durante a exploração.",
	"Use os pátios e postos de apoio para interromper a linha de visão dos infectados.",
	"No porto e na ferrovia, permaneça junto ao terminal após derrotar os infectados.",
	"Na ferrovia, alcance a extração em até 150 segundos após liberar a via.",
	"Escolha a dificuldade antes de iniciar uma missão; o nível fica fixo até o fim da partida.",
	"No Difícil e Pesadelo, algumas ondas especiais aumentam a resistência, a cadência ou o dano dos infectados."
]
static var last_index := -1

static func next_tip() -> String:
	var count := TIPS.size()
	var index := randi_range(0,count-1) if last_index < 0 else randi_range(0,count-2)
	if last_index >= 0 and index >= last_index:
		index += 1
	last_index = index
	return TIPS[index]
