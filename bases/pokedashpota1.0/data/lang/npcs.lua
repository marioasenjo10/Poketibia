-- Personajes del mapa que no son de la historia. Orden: español, portugués, inglés.
-- Las palabras entre {llaves} son las que el jugador puede decir: cada script admite las de los tres idiomas.

-- mensajes comunes de cualquier NPC (data/npc/lib/npcsystem/npchandler.lua)
i18nAdd("npc.greet", "Hola, |PLAYERNAME|.", "Olá, |PLAYERNAME|.", "Greetings, |PLAYERNAME|.")
i18nAdd("npc.farewell", "Hasta luego, |PLAYERNAME|.", "Até logo, |PLAYERNAME|.", "Good bye, |PLAYERNAME|.")
i18nAdd("npc.bye", "Hasta luego.", "Até logo.", "Good bye.")
i18nAdd("npc.buy", "¿Quieres comprar |ITEMCOUNT| |ITEMNAME| por |TOTALCOST| monedas de oro?",
	"Quer comprar |ITEMCOUNT| |ITEMNAME| por |TOTALCOST| moedas de ouro?",
	"Do you want to buy |ITEMCOUNT| |ITEMNAME| for |TOTALCOST| gold coins?")
i18nAdd("npc.sell", "¿Quieres vender |ITEMCOUNT| |ITEMNAME| por |TOTALCOST| monedas de oro?",
	"Quer vender |ITEMCOUNT| |ITEMNAME| por |TOTALCOST| moedas de ouro?",
	"Do you want to sell |ITEMCOUNT| |ITEMNAME| for |TOTALCOST| gold coins?")
i18nAdd("npc.here", "Aquí tienes.", "Aqui está.", "Here you are.")
i18nAdd("npc.onsell", "Aquí tienes, |TOTALCOST| monedas de oro.", "Aqui está, |TOTALCOST| moedas de ouro.", "Here you are, |TOTALCOST| gold.")
i18nAdd("npc.bought", "Has comprado |ITEMCOUNT|x |ITEMNAME| por |TOTALCOST| de oro.",
	"Você comprou |ITEMCOUNT|x |ITEMNAME| por |TOTALCOST| de ouro.", "Bought |ITEMCOUNT|x |ITEMNAME| for |TOTALCOST| gold.")
i18nAdd("npc.sold", "Has vendido |ITEMCOUNT|x |ITEMNAME| por |TOTALCOST| de oro.",
	"Você vendeu |ITEMCOUNT|x |ITEMNAME| por |TOTALCOST| de ouro.", "Sold |ITEMCOUNT|x |ITEMNAME| for |TOTALCOST| gold.")
i18nAdd("npc.no_money", "No tienes suficiente dinero.", "Você não tem dinheiro suficiente.", "You don't have enough money.")
i18nAdd("npc.missing_item", "No tienes tantos.", "Você não tem tantos.", "You don't have so many.")
i18nAdd("npc.need_item", "No tienes ese objeto.", "Você não tem esse item.", "You do not have this object.")
i18nAdd("npc.no_space", "No puedes cargar con eso.", "Você não consegue carregar isso.", "You do not have enough capacity.")
i18nAdd("npc.no_more_space", "No puedes cargar con todo.", "Você não consegue carregar tudo.", "You do not have enough capacity for all items.")
i18nAdd("npc.decline", "Pues nada.", "Então não.", "Then not.")
i18nAdd("npc.trade", "Claro, echa un vistazo a lo que tengo.", "Claro, dê uma olhada no que eu tenho.", "Of course, just browse through my wares.")
i18nAdd("npc.no_shop", "Lo siento, no ofrezco nada.", "Desculpe, não estou oferecendo nada.", "Sorry, I'm not offering anything.")
i18nAdd("npc.close_shop", "Gracias, vuelve cuando necesites algo más.", "Obrigado, volte quando precisar de mais alguma coisa.",
	"Thank you, come back whenever you're in need of something else.")
i18nAdd("npc.already", "|PLAYERNAME|, ya estoy hablando contigo.", "|PLAYERNAME|, já estou falando com você.", "|PLAYERNAME|, I am already talking to you.")
i18nAdd("npc.min_level", "Necesitas ser nivel %d para comprar esto.", "Você precisa ser nível %d para comprar isto.", "You need to be level %d to buy this.")
i18nAdd("npc.gold_cost", "%d monedas de oro", "%d moedas de ouro", "%d gold coins")
i18nAdd("npc.free", "nada", "nada", "nothing")
i18nAdd("npc.need_vip", "Lo siento, necesitas ser VIP.", "Desculpe, mas você precisa ser VIP.", "Sorry, you need to be VIP.")
i18nAdd("npc.travel_level", "Antes tienes que llegar al nivel %d.", "Você precisa atingir o nível %d antes.", "You need to reach level %d first.")
i18nAdd("npc.travel_blood", "¡Primero límpiate esa sangre! No vas a estropear mi vehículo.",
	"Primeiro limpe esse sangue! Você não vai estragar meu veículo.", "First get rid of those blood stains! You are not going to ruin my vehicle!")
i18nAdd("npc.bon_voyage", "¡Buen viaje!", "Boa viagem!", "Have a good trip!")
i18nAdd("npc.maybe_later", "Quizá en otro momento.", "Talvez uma outra hora.", "Maybe next time.")

-- Centro Pokémon
i18nAdd("center.title", "Centro Pokémon", "Centro Pokémon", "Pokemon Center")
i18nAdd("center.healed", "¡Tú y tus Pokémon estáis curados!", "Você e seus Pokémon foram curados!", "You and your Pokemon have been healed!")

-- tiendas de Henry, Mark y Architect (data/npc/scripts/default.lua)
i18nAdd("shop.greet", "Hola, |PLAYERNAME|. Vendo cosas básicas: dime {trade}.", "Olá, |PLAYERNAME|. Vendo o essencial: diga {trade}.",
	"Hello |PLAYERNAME|. I {trade} essential stuff.")
i18nAdd("shop.furniture", "Hola, |PLAYERNAME|. Vendo muebles para la casa: dime {trade}.", "Olá, |PLAYERNAME|. Eu faço {trade} com móveis para casa.",
	"Hello |PLAYERNAME|. I {trade} house furniture.")
i18nAdd("shop.decline", "¿|TOTALCOST| de oro es demasiado para ti?", "|TOTALCOST| de ouro é muito para você?", "Is |TOTALCOST| gold coins too much for you?")

-- coleccionista de tokens
i18nAdd("tokens.greet", "Hola, |PLAYERNAME|. Colecciono tokens y a cambio te ofrezco {premierball} y {bags} personalizadas.",
	"Oi |PLAYERNAME|. Coleciono tokens, posso te oferecer {premierball} e {bags} customizadas por eles!",
	"Hello |PLAYERNAME|. I collect tokens. I can trade you {premierball}s and custom {bags} for them!")
i18nAdd("tokens.help", "Me interesan tus tokens. ¿Quieres cambiarlos por {premierball}s o por {bags}?",
	"Olá, estou interessado em seus tokens. Deseja trocá-los por {premierball}s ou {bags}?",
	"I'm interested in your tokens. Do you want to trade them for {premierball}s or {bags}?")
i18nAdd("tokens.how_many", "¿Cuántos tokens quieres cambiar por Premier Balls?", "Quantos tokens deseja trocar por premierball?",
	"How many tokens do you want to trade for Premier Balls?")
i18nAdd("tokens.confirm_balls", "¿Cambias %d tokens por %d Premier Balls?", "Gostaria de trocar %d tokens por %d premierballs?",
	"Trade %d tokens for %d Premier Balls?")
i18nAdd("tokens.got_balls", "Aquí tienes tus Premier Balls. ¡Vuelve cuando quieras!", "Aqui estão suas premierballs. Volte sempre!",
	"Here are your Premier Balls. Come back anytime!")
i18nAdd("tokens.not_enough", "No tienes tantos tokens.", "Você não possui todos esses tokens!", "You don't have that many tokens!")
i18nAdd("tokens.bags", "Tengo bags de estos Pokémon: %s. ¿Cuál quieres?", "Possuo bags dos seguintes pokémons: %s. Qual deseja?",
	"I have bags of these Pokemon: %s. Which one do you want?")
i18nAdd("tokens.confirm_bag", "¿Cambias %d tokens por una %s bag?", "Deseja trocar %d tokens por uma %s bag?", "Trade %d tokens for a %s bag?")
i18nAdd("tokens.got_bag", "Aquí tienes tu bag. ¡Vuelve cuando quieras!", "Aqui está sua bag. Volte sempre!", "Here is your bag. Come back anytime!")

-- Red
i18nAdd("red.greet", "|PLAYERNAME|... Si me has encontrado, sabes quién soy y qué intento hacer. ¿Has venido a desafiarme? Pues venga... tengo cosas que hacer.",
	"|PLAYERNAME|... Se me encontrou, sabe quem sou e o que estou tentando fazer. Veio até aqui me desafiar? Se for isso, vamos logo... tenho mais o que fazer...",
	"|PLAYERNAME|... If you found me, you know who I am and what I'm trying to do. Did you come to challenge me? Then hurry up... I have things to do.")
i18nAdd("red.go", "¡Vete ya, no tengo tiempo que perder contigo!", "Vá de uma vez, não tenho tempo a perder com você!",
	"Just go, I have no time to waste on you!")
i18nAdd("red.mew", "¡Sí! ¡El legendario Mew me derrotó! Pero me haré más fuerte e intentaré capturarlo otra vez.",
	"Sim! O lendário Mew me derrotou! Mas ficarei mais forte e tentarei capturá-lo mais uma vez!",
	"Yes! The legendary Mew beat me! But I'll get stronger and try to catch it again!")
i18nAdd("red.accept", "Ya que me estás molestando, quiero ver de qué eres capaz.", "Já que está me incomodando, quero ver do que você é capaz!",
	"Since you're bothering me, let's see what you can do!")
i18nAdd("red.already", "Ya me has vencido. ¡No me molestes más!", "Você já me venceu, agora não me atrapalhe mais!",
	"You already beat me. Now stop bothering me!")
i18nAdd("red.level", "No lucho contra novatos. Vuelve a partir del nivel %d.", "Não batalho com noobs. Volte após o level %d.",
	"I don't battle rookies. Come back after level %d.")
i18nAdd("red.no_mew", "¡No intentes engañarme! Sé que tú tampoco has podido vencer a ese legendario.",
	"Não tente me enganar! Sei que também não conseguiu derrotar aquele lendário!",
	"Don't try to fool me! I know you couldn't beat that legendary either!")
i18nAdd("red.stone", "¡Impresionante que hayas vencido al legendario Mew! Toma esta piedra antigua, quizá sepas qué hacer con ella.",
	"Impressionante você ter derrotado o lendário Mew! Tome esta pedra antiga, talvez você saiba o que fazer com ela!",
	"Impressive, you beat the legendary Mew! Take this ancient stone, maybe you'll know what to do with it!")
i18nAdd("red.stone_given", "¿Qué has hecho con la piedra que te di?", "O que fez com a pedra que te dei?", "What did you do with the stone I gave you?")
i18nAdd("red.insult", "¿Es un insulto?", "Isso é um insulto?", "Is that an insult?")
i18nAdd("red.level_talk", "No hablo con novatos. Vuelve a partir del nivel %d.", "Não converso com noobs. Volte após o level %d.",
	"I don't talk to rookies. Come back after level %d.")
i18nAdd("red.won", "Enhorabuena, %s, ha sido un combate durísimo.", "Parabéns, %s, foi uma batalha árdua!", "Congratulations, %s, that was a tough battle!")
i18nAdd("red.won_hint", "¡Espera, %s! Ya que me has vencido, quizá puedas derrotar al único Pokémon que no he podido capturar. Si lo vences, avísame y te daré un objeto muy antiguo.",
	"Espere, %s! Já que me venceu, talvez você seja capaz de derrotar aquele único pokémon que não fui capaz de capturar! Se o derrotar, me informe e lhe darei um artefato muito antigo.",
	"Wait, %s! Since you beat me, maybe you can defeat the one Pokemon I couldn't catch! If you do, tell me and I'll give you a very ancient artifact.")
i18nAdd("red.better_luck", "¡Más suerte la próxima vez, %s!", "Mais sorte na próxima tentativa, %s!", "Better luck next time, %s!")

-- anciano
i18nAdd("elder.greet", "Mmm, te llamas |PLAYERNAME|, ¿verdad? Tengo más de 100 años y he aprendido mucho de los Pokémon, incluso de sus ancestros. ¿En qué puede ayudarte este anciano?",
	"Hmmmm, seu nome é |PLAYERNAME|, não é mesmo? Tenho mais de 100 anos e em minha vida aprendi muito sobre os pokémons, inclusive seus ancestrais. Em que um velho ancião como eu poderia te ajudar?",
	"Hmmm, your name is |PLAYERNAME|, isn't it? I'm over 100 years old and I've learned a lot about Pokemon, even about their ancestors. How could an old man like me help you?")
i18nAdd("elder.bye", "¡Anda, vive la vida a tope!", "Vá, jovem, viva sua vida plenamente!", "Go, young one, live your life to the fullest!")
i18nAdd("elder.quest", "No necesito tu ayuda con misiones: en mi vida ya las completé todas.",
	"Veja, não preciso da sua ajuda para quests, pois em minha vida já completei todas.",
	"I don't need your help with quests: I've completed them all in my life.")
i18nAdd("elder.pokemon", "En mi vida he llegado a ver todos los Pokémon, incluso a sus ancestros más raros.",
	"Durante minha vida eu consegui ver todos os pokémons, inclusive seus mais raros ancestrais.",
	"In my life I managed to see every Pokemon, even their rarest ancestors.")
i18nAdd("elder.ancient", "Sí, hace muchísimo existían los Pokémon ancestrales, los {ancient} o {elder}. Tenían una fuerza extraordinaria. Quién sabe si habrá una forma de que un Pokémon vuelva a su forma ancestral... Si tuviera al menos una {pista}...",
	"Sim, muito antigamente existiam os pokémons ancestrais, conhecidos como {ancient}s ou {elder}s. Eles possuíam uma força extraordinária. Quem sabe não existe uma forma de um pokémon retornar à sua forma ancestral? Ah... se pelo menos eu tivesse uma {pista}...",
	"Yes, long ago there were ancestral Pokemon, known as {ancient} or {elder} ones. They had extraordinary strength. I wonder if there's a way for a Pokemon to return to its ancestral form... If only I had a {clue}...")
i18nAdd("elder.clue", "Verás: si me traes pistas o información, quizá descubra cómo devolver un Pokémon a su forma ancestral. Un {jeroglifico} antiguo, por ejemplo.",
	"Veja, meu jovem, se me trouxer pistas ou informações talvez eu possa descobrir como regredir um pokémon para sua forma ancestral. Um {hieroglifo} antigo, por exemplo.",
	"If you bring me clues or information, maybe I can find out how to return a Pokemon to its ancestral form. An ancient {hieroglyph}, for instance.")
i18nAdd("elder.stone", "¡Por Arceus! ¿Cómo has conseguido este jeroglífico? Da igual, creo que puedo hacer con él una piedra... Necesito un momento... Listo, aquí tienes una {stone} que devuelve a los Pokémon a su forma ancestral, aunque puede que con una no baste.",
	"Por Arceus! Como conseguiu este hieróglifo!? Isso não importa, acho que talvez consiga fazer uma pedra com isso, mas preciso de tempo... Pronto, aqui está uma {stone} que consegue regredir pokémons, mas talvez uma única não seja suficiente.",
	"By Arceus! How did you get this hieroglyph? Never mind, I think I can make a stone with it... I need some time... Done, here is a {stone} that can revert Pokemon, though one may not be enough.")
i18nAdd("elder.no_hieroglyph", "Cierto. Quizá un jeroglífico antiguo tenga la respuesta que llevo media vida buscando. Si consigues uno, tráemelo y compartiré contigo parte de lo que sé.",
	"Verdade, jovem. Talvez um hieróglifo antigo tenha a resposta que passei boa parte da minha vida procurando. Se conseguir um, por favor, me entregue e te recompensarei com parte do meu conhecimento!",
	"True. Maybe an ancient hieroglyph holds the answer I've spent much of my life looking for. If you get one, bring it to me and I'll reward you with some of my knowledge!")

-- coleccionista de Pokémon
i18nAdd("collector.greet", "Hola, |PLAYERNAME|. Compro Pokémon: dime el nombre del que quieras venderme.",
	"Olá |PLAYERNAME|. Eu compro pokémons: diga o nome do que você quer me vender.",
	"Hello |PLAYERNAME|. I buy Pokemon. Just say the name of the Pokemon you wanna sell me.")
i18nAdd("collector.ok", "Vale.", "Tudo bem.", "Ok then.")
i18nAdd("collector.say_name", "Solo dime el nombre del Pokémon que quieras venderme.", "É só dizer o nome do pokémon que você quer me vender.",
	"Just say the name of the Pokemon you wanna sell me.")
i18nAdd("collector.dislike", "Ese Pokémon no me interesa.", "Não gosto desse pokémon.", "I do not like this Pokemon.")
i18nAdd("collector.in_use", "Lo siento, no puede ser mientras lo tienes fuera.", "Desculpe, não é possível enquanto o pokémon está fora.",
	"Sorry, not possible while using the Pokemon.")
i18nAdd("collector.paid", "Toma %d por tu %s boost %d. ¡Gracias!", "Tome %d pelo seu %s boost %d. Obrigado!", "Take %d for your %s boost %d. Thanks!")
i18nAdd("collector.none", "No tienes ese Pokémon.", "Você não tem esse pokémon.", "You do not have this Pokemon.")

-- sacerdote
i18nAdd("priest.greet", "Hola, |PLAYERNAME|. Puedo {bendecir}te para que pierdas mucha menos experiencia al morir.",
	"Oi |PLAYERNAME|. Sou capaz de te {benzer} para perder bem menos experiência ao morrer.",
	"Hello |PLAYERNAME|. I can {bless} you so you lose much less experience when you die.")
i18nAdd("priest.ask", "¿Quieres una bendición por %d?", "Deseja receber uma bênção por %d?", "Do you want a blessing for %d?")
i18nAdd("priest.already", "Ya tienes la bendición. ¡Buen viaje!", "Você já está benzido, boa jornada!", "You are already blessed. Safe travels!")
i18nAdd("priest.done", "Muy bien, ya tienes mi bendición. Sigue tu viaje en paz.", "Muito bem, foi abençoado por mim! Continue sua jornada em paz.",
	"Very well, you have my blessing. Continue your journey in peace.")
i18nAdd("priest.voice", "Tengo poderes divinos.", "Tenho poderes divinos.", "I have divine powers.")

-- viaje al Safari (Cerinorr)
i18nAdd("safari.greet", "Bienvenido, |PLAYERNAME|. ¡Puedo ofrecerte un viaje al {saffari}!",
	"Bem-vindo, |PLAYERNAME|. Posso te oferecer uma viagem pelo {saffari}!", "Welcome, |PLAYERNAME|. I can offer you a trip to the {saffari}!")
i18nAdd("safari.confirm", "¿Quieres entrar en el Safari pagando |TRAVELCOST|?", "Deseja entrar no Safari pagando |TRAVELCOST|?",
	"Do you want to enter the Safari for |TRAVELCOST|?")
i18nAdd("safari.bye", "Hasta pronto. ¡Recomienda el Safari a tus amigos!", "Até mais. Recomende o Safari para seus amigos.",
	"See you. Recommend the Safari to your friends!")

-- inscripción a eventos (Manager)
i18nAdd("events.greet", "Hago las inscripciones del evento de la {bag} premiada, la gold {arena}, la arena {pvp} y el {futbol}.",
	"Faço inscrição para o evento {bag} premiada, gold {arena}, {pvp} arena e {futebol}!",
	"I sign people up for the prize {bag} event, the gold {arena}, the {pvp} arena and {soccer}!")
i18nAdd("events.one_ip", "Solo se permite inscribir una conexión por evento.", "É permitido que apenas 1 IP esteja inscrito em eventos.",
	"Only one connection per IP can sign up for events.")
i18nAdd("events.signed", "Inscripción hecha. Espera y te llevaremos al evento.",
	"Você foi inscrito com sucesso. Agora basta aguardar que será transportado automaticamente ao evento.",
	"You're signed up. Just wait and you'll be taken to the event.")
i18nAdd("events.already", "Ya estás inscrito.", "Você já está inscrito!", "You are already signed up!")
i18nAdd("events.level", "Necesitas al menos el nivel 5 para participar.", "Você precisa ter no mínimo level 5 para participar!",
	"You need to be at least level 5 to take part!")
i18nAdd("events.closed", "Ese evento no está abierto ahora.", "Este evento não está aberto no momento!", "That event isn't open right now!")
i18nAdd("events.voice", "¡Los eventos son cosa mía!", "Eventos são comigo mesmo!", "Events are my thing!")

-- intercambio de Ramón
i18nAdd("ramon.greet", "¡Hola, |PLAYERNAME|! Soy Ramón, marinero de Ciudad Carmín. Llevo meses buscando un Spearow... ¿Me lo {cambias} por mi Farfetch'd?",
	"Oi, |PLAYERNAME|! Sou o Ramón, marinheiro de Vermilion City. Há meses procuro um Spearow... Você o {troca} pelo meu Farfetch'd?",
	"Hi, |PLAYERNAME|! I'm Ramon, a sailor from Vermilion City. I've been looking for a Spearow for months... Would you {trade} it for my Farfetch'd?")
i18nAdd("ramon.farewell", "¡Buen viento, |PLAYERNAME|!", "Bons ventos, |PLAYERNAME|!", "Fair winds, |PLAYERNAME|!")
i18nAdd("ramon.bye", "¡Buen viento!", "Bons ventos!", "Fair winds!")
i18nAdd("ramon.thanks", "¡Gracias otra vez por el Spearow! Cuida bien de mi Farfetch'd: vuela de maravilla.",
	"Obrigado de novo pelo Spearow! Cuide bem do meu Farfetch'd: ele voa que é uma maravilha.",
	"Thanks again for the Spearow! Take good care of my Farfetch'd: it flies beautifully.")
i18nAdd("ramon.offer", "Mi Farfetch'd es un gran Pokémon y puede llevarte volando (dile 'order' sobre ti). Solo lo cambio una vez, por un Spearow. ¿Trato hecho? {si} / {no}",
	"Meu Farfetch'd é um ótimo Pokémon e pode te levar voando (use 'order' em você). Só troco uma vez, por um Spearow. Fechado? {sim} / {nao}",
	"My Farfetch'd is a great Pokemon and can fly you around (use 'order' on yourself). I'll only trade it once, for a Spearow. Deal? {yes} / {no}")
i18nAdd("ramon.put_away", "Primero guarda tu Spearow en su Poké Ball y vuelve a decirme {cambias}.",
	"Primeiro guarde seu Spearow na Poké Ball e me diga {troca} de novo.",
	"First put your Spearow back in its Poke Ball and tell me {trade} again.")
i18nAdd("ramon.no_spearow", "No llevas ningún Spearow. Hay muchos por los caminos de Kanto: captura uno y vuelve.",
	"Você não tem nenhum Spearow. Há muitos pelos caminhos de Kanto: capture um e volte.",
	"You don't have a Spearow. There are plenty on the roads of Kanto: catch one and come back.")
i18nAdd("ramon.failed", "Vaya, algo ha fallado. Inténtalo otra vez.", "Ops, algo deu errado. Tente de novo.", "Oops, something went wrong. Try again.")
i18nAdd("ramon.deal", "¡Trato hecho! Aquí tienes a mi Farfetch'd. Puede llevarte volando por todo Kanto. ¡Cuídalo mucho!",
	"Fechado! Aqui está meu Farfetch'd. Ele pode te levar voando por toda Kanto. Cuide bem dele!",
	"Deal! Here's my Farfetch'd. It can fly you all over Kanto. Take good care of it!")
i18nAdd("ramon.traded", "Has cambiado tu Spearow por el Farfetch'd de Ramón. ¡Puede volar!",
	"Você trocou seu Spearow pelo Farfetch'd do Ramón. Ele voa!", "You traded your Spearow for Ramon's Farfetch'd. It can fly!")
i18nAdd("ramon.sorry", "Qué pena... Si cambias de idea, aquí estaré.", "Que pena... Se mudar de ideia, estarei aqui.", "What a pity... If you change your mind, I'll be here.")

-- recados de Nate
i18nAdd("nate.greet", "Hola, |PLAYERNAME|. Necesito unas cosas que no encuentro por ningún lado. ¿Me quieres {ayudar}?",
	"Olá |PLAYERNAME|. Estou precisando de alguns itens que não encontro em lugar nenhum. Pode me {ajudar}?",
	"Hello |PLAYERNAME|. I need some items I can't find anywhere. Can you {help} me?")
i18nAdd("nate.voice", "No encuentro esas cosas por ningún lado.", "Não encontro esses itens em lugar algum.", "I can't find those items anywhere.")
i18nAdd("nate.choose", "Puedo darte una misión {facil}, {media} o {dificil}. Las difíciles suelen dar mejor premio. ¿Cuál prefieres?",
	"Posso te passar uma missão {facil}, {media} ou {dificil}, mas lembre-se que missões difíceis geralmente trazem melhores recompensas. Qual prefere?",
	"I can give you an {easy}, {medium} or {hard} mission. Hard ones usually pay better. Which do you want?")
i18nAdd("nate.come_back", "Vuelve con {%d %s}, o dentro de %d segundos.", "Volte com {%d %s} ou daqui a %d segundos.", "Come back with {%d %s}, or in %d seconds.")
i18nAdd("nate.reward", "¡Buen trabajo! Toma %d tokens de premio. Ahora tienes %d.", "Bom trabalho! Pegue %d tokens como recompensa. Novo saldo: %d.",
	"Good job! Take %d tokens as a reward. New balance: %d.")
i18nAdd("nate.already", "Ya has cogido tu premio. Vuelve dentro de %d segundos.", "Já pegou seu prêmio de hoje. Retorne daqui a %d segundos.",
	"You already got your prize. Come back in %d seconds.")
i18nAdd("nate.problem", "Hay un problema que ya se ha avisado a los GM.", "Encontramos um problema que já foi reportado para os GMs.",
	"There's a problem that has been reported to the GMs.")
i18nAdd("nate.today", "Sé que eres bueno. A ver si hoy me traes {%d %s}.", "Sei que você é bom. Vamos ver se hoje você consegue me trazer {%d %s}.",
	"I know you're good. Let's see if today you can bring me {%d %s}.")
i18nAdd("nate.help", "No te he entendido. ¿Quieres {ayudar}me con una {task}?", "Não entendi. Gostaria de me {ajudar} com uma {task}?",
	"I didn't get that. Would you like to {help} me with a {task}?")
i18nAdd("nate.help_choose", "No te he entendido. ¿Quieres una tarea {facil}, {media} o {dificil}?",
	"Não entendi. Gostaria de uma task {facil}, {media} ou {dificil}?", "I didn't get that. Do you want an {easy}, {medium} or {hard} task?")
i18nAdd("julie.voice_line", "Siempre busco al mejor capturador.", "Estou sempre procurando o melhor capturador.", "I'm always looking for the best catcher.")

-- banco (Eva)
i18nAdd("bank.account_1", "Todo el mundo tiene una. La gran ventaja es que puedes usar tu dinero en cualquier oficina del Banco Pokedash...",
	"Todo mundo tem uma. A grande vantagem é que você pode usar seu dinheiro em qualquer agência do Banco Pokedash...",
	"Every Pokedashian has one. The big advantage is that you can access your money in every branch of the Pokedashian Bank! ...")
i18nAdd("bank.account_2", "¿Quieres saber más de las funciones {basicas} de tu cuenta, de las {avanzadas}, o ya te estás aburriendo?",
	"Quer saber mais sobre as funções {basicas} da sua conta, as {avancadas}, ou já está entediado?",
	"Would you like to know more about the {basic} functions of your bank account, the {advanced} functions, or are you already bored, perhaps?")
i18nAdd("bank.richest", "¡Debes de ser de las personas más ricas del mundo! Tienes %d de oro en la cuenta.",
	"Você deve ser uma das pessoas mais ricas do mundo! Seu saldo é de %d de ouro.",
	"I think you must be one of the richest inhabitants in the world! Your account balance is %d gold.")
i18nAdd("bank.ten_millions", "¡Ya llevas diez millones y sigue creciendo! Tienes %d de oro en la cuenta.",
	"Você já fez dez milhões e continua crescendo! Seu saldo é de %d de ouro.",
	"You have made ten millions and it still grows! Your account balance is %d gold.")
i18nAdd("bank.million", "¡Has llegado al número mágico del millón! Tienes %d de oro en la cuenta.",
	"Uau, você chegou ao número mágico de um milhão! Seu saldo é de %d de ouro!",
	"Wow, you have reached the magic number of a million gp!!! Your account balance is %d gold!")
i18nAdd("bank.pretty_penny", "Has juntado un buen dinero. Tienes %d de oro en la cuenta.",
	"Você juntou uma boa grana. Seu saldo é de %d de ouro.",
	"You certainly have made a pretty penny. Your account balance is %d gold.")
i18nAdd("bank.balance", "Tienes %d de oro en la cuenta.",
	"Seu saldo é de %d de ouro.",
	"Your account balance is %d gold.")
i18nAdd("bank.not_enough_gold", "No tienes suficiente oro.",
	"Você não tem ouro suficiente.",
	"You do not have enough gold.")
i18nAdd("bank.ask_deposit", "¿Seguro que quieres ingresar %d de oro?",
	"Quer mesmo depositar %d de ouro?",
	"Would you really like to deposit %d gold?")
i18nAdd("bank.how_much_deposit", "Dime cuánto oro quieres ingresar.",
	"Diga quanto ouro você quer depositar.",
	"Please tell me how much gold it is you would like to deposit.")
i18nAdd("bank.cant_deposit", "Lo siento, no puedes ingresar tanto.",
	"Desculpe, você não pode depositar tanto.",
	"Sorry, but you can't deposit that much.")
i18nAdd("bank.deposited", "Listo, he sumado %d de oro a tu {saldo}. Puedes {retirar} tu dinero cuando quieras.",
	"Pronto, adicionei %d de ouro ao seu {saldo}. Você pode {sacar} seu dinheiro quando quiser.",
	"Alright, we have added the amount of %d gold to your {balance}. You can {withdraw} your money anytime you want to.")
i18nAdd("bank.as_you_wish", "Como quieras. ¿Puedo ayudarte en algo más?",
	"Como quiser. Posso ajudar em mais alguma coisa?",
	"As you wish. Is there something else I can do for you?")
i18nAdd("bank.ask_withdraw", "¿Seguro que quieres retirar %d de oro de tu cuenta?",
	"Tem certeza de que quer sacar %d de ouro da sua conta?",
	"Are you sure you wish to withdraw %d gold from your bank account?")
i18nAdd("bank.not_in_account", "No tienes tanto oro en la cuenta.",
	"Não há ouro suficiente na sua conta.",
	"There is not enough gold on your account.")
i18nAdd("bank.how_much_withdraw", "Dime cuánto oro quieres retirar.",
	"Diga quanto ouro você quer sacar.",
	"Please tell me how much gold you would like to withdraw.")
i18nAdd("bank.withdrawn", "Aquí tienes, %d de oro. Si necesitas algo más, dímelo.",
	"Aqui está, %d de ouro. Se precisar de mais alguma coisa, é só falar.",
	"Here you are, %d gold. Please let me know if there is something else I can do for you.")
i18nAdd("bank.no_room", "¡Eh, espera! No te caben tantas monedas. No quiero que se te caigan al suelo; ¡vuelve con un carro!",
	"Opa, calma, você não tem espaço para carregar tantas moedas. Não quero que caiam no chão, talvez volte com um carrinho!",
	"Whoah, hold on, you have no room in your inventory to carry all those coins. I don't want you to drop it on the floor, maybe come back with a cart!")
i18nAdd("bank.king", "¡El cliente manda! Vuelve cuando quieras {retirar} tu dinero.",
	"O cliente manda! Volte quando quiser {sacar} seu dinheiro.",
	"The customer is king! Come back anytime you want to if you wish to {withdraw} your money.")
i18nAdd("bank.how_much_transfer", "Dime cuánto oro quieres transferir.",
	"Diga quanto ouro você quer transferir.",
	"Please tell me the amount of gold you would like to transfer.")
i18nAdd("bank.transfer_to", "¿A quién quieres transferir %d de oro?",
	"Para quem você quer transferir %d de ouro?",
	"Who would you like to transfer %d gold to?")
i18nAdd("bank.transfer_self", "¡Dime el nombre de quien va a recibir tu oro!",
	"Diga o nome de quem vai receber seu ouro!",
	"Tell me the name of the person who receives your gold!")
i18nAdd("bank.transfer_confirm", "¿Quieres transferir %d de oro a %s?",
	"Quer transferir %d de ouro para %s?",
	"So you would like to transfer %d gold to %s?")
i18nAdd("bank.no_player", "Ese jugador no existe.",
	"Esse jogador não existe.",
	"This player does not exist.")
i18nAdd("bank.transfer_fail", "No puedes transferir dinero a esa cuenta.",
	"Você não pode transferir dinheiro para essa conta.",
	"You cannot transfer money to this account.")
i18nAdd("bank.transferred", "Muy bien. Has transferido %d de oro a %s.",
	"Muito bem. Você transferiu %d de ouro para %s.",
	"Very well. You have transferred %d gold to %s.")
i18nAdd("bank.something_else", "De acuerdo. ¿Puedo ayudarte en algo más?",
	"Tudo bem. Posso ajudar em mais alguma coisa?",
	"Alright, is there something else I can do for you?")
i18nAdd("bank.how_many_platinum", "¿Cuántas monedas de platino quieres?",
	"Quantas moedas de platina você quer?",
	"How many platinum coins would you like to get?")
i18nAdd("bank.no_gold_coins", "Lo siento, no tienes suficientes monedas de oro.",
	"Desculpe, você não tem moedas de ouro suficientes.",
	"Sorry, you do not have enough gold coins.")
i18nAdd("bank.gold_to_platinum", "¿Te cambio %d monedas de oro por %d de platino?",
	"Quer que eu troque %d moedas de ouro por %d de platina?",
	"So you would like me to change %d of your gold coins into %d platinum coins?")
i18nAdd("bank.here", "Aquí tienes.",
	"Aqui está.",
	"Here you are.")
i18nAdd("bank.help_else", "Bueno, ¿puedo ayudarte en otra cosa?",
	"Bem, posso ajudar com outra coisa?",
	"Well, can I help you with something else?")
i18nAdd("bank.platinum_into", "¿Quieres cambiar tus monedas de platino por oro ({gold}) o por cristal ({crystal})?",
	"Quer trocar suas moedas de platina por ouro ({gold}) ou cristal ({crystal})?",
	"Would you like to change your platinum coins into {gold} or {crystal}?")
i18nAdd("bank.platinum_how_many_gold", "¿Cuántas monedas de platino quieres cambiar por oro?",
	"Quantas moedas de platina você quer trocar por ouro?",
	"How many platinum coins would you like to change into gold?")
i18nAdd("bank.how_many_crystal", "¿Cuántas monedas de cristal quieres?",
	"Quantas moedas de cristal você quer?",
	"How many crystal coins would you like to get?")
i18nAdd("bank.no_platinum_coins", "Lo siento, no tienes suficientes monedas de platino.",
	"Desculpe, você não tem moedas de platina suficientes.",
	"Sorry, you do not have enough platinum coins.")
i18nAdd("bank.platinum_to_gold", "¿Te cambio %d monedas de platino por %d de oro?",
	"Quer que eu troque %d moedas de platina por %d de ouro?",
	"So you would like me to change %d of your platinum coins into %d gold coins for you?")
i18nAdd("bank.platinum_to_crystal", "¿Te cambio %d monedas de platino por %d de cristal?",
	"Quer que eu troque %d moedas de platina por %d de cristal?",
	"So you would like me to change %d of your platinum coins into %d crystal coins for you?")
i18nAdd("bank.how_many_crystal_change", "¿Cuántas monedas de cristal quieres cambiar por platino?",
	"Quantas moedas de cristal você quer trocar por platina?",
	"How many crystal coins would you like to change into platinum?")
i18nAdd("bank.no_crystal_coins", "Lo siento, no tienes suficientes monedas de cristal.",
	"Desculpe, você não tem moedas de cristal suficientes.",
	"Sorry, you do not have enough crystal coins.")
i18nAdd("bank.crystal_to_platinum", "¿Te cambio %d monedas de cristal por %d de platino?",
	"Quer que eu troque %d moedas de cristal por %d de platina?",
	"So you would like me to change %d of your crystal coins into %d platinum coins for you?")
i18nAdd("bank.kw_money", "Podemos {change} tu dinero. También puedes usar tu {cuenta}.",
	"Podemos {change} seu dinheiro. Você também pode usar sua {conta}.",
	"We can {change} money for you. You can also access your {bank account}.")
i18nAdd("bank.kw_change", "En Pokedash hay tres monedas: 100 de oro son 1 de platino y 100 de platino son 1 de cristal. Para cambiar 100 de oro en 1 de platino, di '{change gold}' y luego '1 platinum'.",
	"Existem três moedas em Pokedash: 100 de ouro valem 1 de platina e 100 de platina valem 1 de cristal. Para trocar 100 de ouro por 1 de platina, diga '{change gold}' e depois '1 platinum'.",
	"There are three different coin types in Pokedash: 100 gold coins equal 1 platinum coin, 100 platinum coins equal 1 crystal coin. So if you'd like to change 100 gold into 1 platinum, simply say '{change gold}' and then '1 platinum'.")
i18nAdd("bank.kw_advanced", "Tu cuenta se usa sola cuando quieres alquilar una casa o poner una oferta en el mercado.",
	"Sua conta é usada automaticamente quando você quer alugar uma casa ou fazer uma oferta no mercado.",
	"Your bank account will be used automatically when you want to rent a house or place an offer on an item on the market.")
i18nAdd("bank.kw_help", "Puedes consultar tu {saldo}, {depositar} o {retirar} dinero. También puedes {transferir} dinero a otros personajes que tengan profesión.",
	"Você pode ver seu {saldo}, {depositar} ou {sacar} dinheiro. Também pode {transferir} dinheiro para outros personagens que tenham profissão.",
	"You can check the {balance} of your bank account, {deposit} money or {withdraw} it. You can also {transfer} money to other characters, provided that they have a vocation.")
i18nAdd("bank.kw_job", "Trabajo en este banco. Puedo cambiarte dinero y ayudarte con tu cuenta.",
	"Trabalho neste banco. Posso trocar seu dinheiro e ajudar com sua conta.",
	"I work in this bank. I can change money for you and help you with your bank account.")
i18nAdd("bank.greet", "¡Bienvenido, |PLAYERNAME|! ¿Qué necesitas en el banco Pokedash? Puedes {depositar}, ver tu {saldo} o {retirar} tu dinero.",
	"Bem-vindo, |PLAYERNAME|! O que você precisa no banco Pokedash hoje? Você pode {depositar}, ver seu {saldo} ou {sacar} seu dinheiro.",
	"Welcome |PLAYERNAME|! What business do you have in the Pokedash bank today? You can {deposit}, check your {balance} or {withdraw} your money.")
i18nAdd("bank.voice", "Tu dinero está más seguro en el banco.",
	"É melhor deixar seu dinheiro no banco, onde é seguro.",
	"Better deposit your money in the bank where it's safe.")
