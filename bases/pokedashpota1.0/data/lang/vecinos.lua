-- Textos de los vecinos con encargo (lib/core/vecinos.lua). Orden: español, portugués, inglés.
i18nAdd("neighbour.bye", "Cuídate. Y vuelve por aquí.", "Cuide-se. E volte por aqui.", "Take care. And come back soon.")
i18nAdd("neighbour.hint", "%s busca ayuda en el Centro Pokémon de %s.", "%s precisa de ajuda no Centro Pokémon de %s.", "%s is looking for help at the %s Pokemon Center.")

i18nAdd("neighbour.eirian_start", "Soy Nela, la del quiosco de las fuentes. Hoy he preparado cuarenta bocadillos y he vendido dos. El resto se fue volando, y no es una forma de hablar. ¿Me espantas a esos Wingull?",
	"Sou a Nela, do quiosque das fontes. Hoje preparei quarenta sanduíches e vendi dois. O resto saiu voando, e não é modo de dizer. Você espanta esses Wingull?",
	"I am Nela, from the kiosk by the fountains. I made forty sandwiches today and sold two. The rest flew away, and I mean that literally. Will you scare off those Wingull?")
i18nAdd("neighbour.eirian_doing", "Hay muchos al suroeste, en la playa. Si uno te mira fijamente, es que llevas comida.",
	"Há muitos a sudoeste, na praia. Se um deles olhar fixo para você, é porque você tem comida.",
	"There are plenty on the beach to the southwest. If one stares at you, you are carrying food.")
i18nAdd("neighbour.eirian_done", "¡Hoy he vendido los cuarenta! Bueno, treinta y nueve. A un Wingull pequeño le he dado uno. No se lo digas a nadie.",
	"Hoje vendi os quarenta! Bom, trinta e nove. Dei um para um Wingull pequeno. Não conte a ninguém.",
	"I sold all forty today! Well, thirty-nine. I gave one to a little Wingull. Tell no one.")
i18nPhrase("Nela, la del quiosco", "Nela, a do quiosque", "Nela, the kiosk keeper")
i18nTask("neighbour_eirian",
	{"Ladrões de sanduíches", "Nela abre o quiosque junto às fontes de Eirian e os Wingull o esvaziam antes do meio-dia. Derrote 30 entre Wingull e Pelipper na costa da ilha."},
	{"Sandwich thieves", "Nela opens her kiosk by the fountains of Eirian and the Wingull empty it before noon. Defeat 30 Wingull and Pelipper along the island coast."})
i18nTaskEs("neighbour_eirian", "Ladrones de bocadillos",
	"Nela abre su quiosco junto a las fuentes de Eirian y los Wingull se lo vacían antes de mediodía. Derrota 30 entre Wingull y Pelipper en la costa de la isla.")

i18nAdd("neighbour.natturu_start", "Soy Aurora. Llevo tres semanas con este cuadro: está el bosque, está la luz y faltan las alas. Se van en cuanto levanto el pincel. ¿Me traes una Beautifly o una Dustox que se esté quieta?",
	"Sou a Aurora. Estou há três semanas neste quadro: a floresta está, a luz está e faltam as asas. Elas vão embora assim que levanto o pincel. Você me traz uma Beautifly ou uma Dustox que fique quieta?",
	"I am Aurora. Three weeks on this painting: the forest is there, the light is there, the wings are missing. They leave the moment I lift my brush. Could you bring me a Beautifly or a Dustox that sits still?")
i18nAdd("neighbour.natturu_doing", "Están entre los árboles, al noreste. No te las quedaré: solo quiero mirarlas un rato.",
	"Estão entre as árvores, a nordeste. Não vou ficar com elas: só quero olhá-las um pouco.",
	"They are among the trees to the northeast. I will not keep them: I only want to look for a while.")
i18nAdd("neighbour.natturu_done", "Ya está terminado. Si lo miras de lejos, parece que se mueven. Si lo miras de cerca, también.",
	"Está terminado. De longe, parece que se mexem. De perto, também.",
	"It is finished. From afar they seem to move. Up close, they do too.")
i18nPhrase("Aurora, pintora", "Aurora, pintora", "Aurora, the painter")
i18nTask("neighbour_natturu",
	{"Asas para um quadro", "Aurora pinta o que vê, mas as borboletas de Natturu não posam. Capture 2 entre Beautifly e Dustox a leste da cidade para que ela desenhe as asas com calma."},
	{"Wings for a painting", "Aurora paints what she sees, but the butterflies of Natturu never pose. Catch 2 Beautifly or Dustox east of town so she can draw their wings in peace."})
i18nTaskEs("neighbour_natturu", "Alas para un cuadro",
	"Aurora pinta lo que ve, pero las mariposas de Natturu no posan. Captura 2 entre Beautifly y Dustox al este de la ciudad para que pueda dibujar sus alas con calma.")

i18nAdd("neighbour.snow_start", "Yago, correos. Los Delibird me han cambiado la saca por la suya. Ayer entregué tres bayas congeladas y una piedra. ¡Y la gente me dio las gracias! Ayúdame antes de que se acostumbren.",
	"Yago, correios. Os Delibird trocaram a minha sacola pela deles. Ontem entreguei três frutas congeladas e uma pedra. E as pessoas agradeceram! Me ajude antes que se acostumem.",
	"Yago, postal service. The Delibird swapped my bag for theirs. Yesterday I delivered three frozen berries and a rock. And people thanked me! Help me before they get used to it.")
i18nAdd("neighbour.snow_doing", "Suelen andar por el hielo del sur. Abrígate: aquí hasta los sellos se congelan.",
	"Costumam andar pelo gelo do sul. Agasalhe-se: aqui até os selos congelam.",
	"They roam the ice to the south. Wrap up: even the stamps freeze here.")
i18nAdd("neighbour.snow_done", "Todo entregado. Menos la piedra: esa la reclama la señora del final de la calle. Dice que es suya.",
	"Tudo entregue. Menos a pedra: a senhora do fim da rua diz que é dela.",
	"Everything delivered. Except the rock: the lady at the end of the street says it is hers.")
i18nPhrase("Yago, el cartero", "Yago, o carteiro", "Yago, the postman")
i18nTask("neighbour_snow",
	{"Pacotes sem remetente", "Na ilha da neve, os Delibird levam os pacotes do correio e entregam outros que ninguém pediu. Derrote 10 Delibird para que Yago recupere a sacola."},
	{"Parcels with no sender", "On the snow island, Delibird carry off the mail and deliver parcels nobody asked for. Defeat 10 Delibird so Yago can get his mailbag back."})
i18nTaskEs("neighbour_snow", "Paquetes sin remite",
	"En la isla de la nieve los Delibird se llevan los paquetes del correo y reparten otros que nadie ha pedido. Derrota 10 Delibird para que Yago recupere su saca.")

i18nAdd("neighbour.lunna_start", "Fermín, tejador. En esta ciudad pongo los clavos de día y me los quitan de noche. Encontré uno en la entrada de la cripta del norte: los Skarmory hacen los nidos con ellos. Yo ahí no bajo. ¿Y tú?",
	"Fermín, telhadista. Nesta cidade eu ponho os pregos de dia e me tiram de noite. Achei um na entrada da cripta do norte: os Skarmory fazem ninhos com eles. Eu não desço lá. E você?",
	"Fermín, roofer. In this town I drive nails by day and lose them by night. I found one at the entrance of the crypt up north: the Skarmory build nests with them. I am not going down there. Are you?")
i18nAdd("neighbour.lunna_doing", "Van en grupo y pegan fuerte: atrae a pocos cada vez. Son de acero y vuelan: el fuego y la electricidad les hacen daño. Las piedras, menos de lo que crees.",
	"Andam em grupo e batem forte: atraia poucos de cada vez. São de aço e voam: o fogo e a eletricidade os machucam. As pedras, menos do que você pensa.",
	"They come in groups and hit hard: draw a few at a time. They are steel and they fly: fire and electricity hurt them. Rocks, less than you would think.")
i18nAdd("neighbour.lunna_done", "Tres noches sin perder un clavo. Ya puedo dormir... si no fuera por lo bien que se oye ahora la lluvia.",
	"Três noites sem perder um prego. Já posso dormir... se não fosse pelo barulho da chuva.",
	"Three nights without losing a nail. I can finally sleep... if only the rain were not so loud now.")
i18nPhrase("Fermin, tejador", "Fermín, telhadista", "Fermín, the roofer")
i18nPhraseEs("Fermin, tejador", "Fermín, tejador")
i18nTask("neighbour_lunna",
	{"Ninhos de pregos", "Toda noite somem pregos dos telhados de Lunna. Fermín seguiu o rastro até a cripta do norte, onde os Skarmory fazem ninhos. Derrote 20 Skarmory."},
	{"Nests of nails", "Every night nails vanish from the roofs of Lunna. Fermín followed the trail to the crypt up north, where Skarmory build their nests. Defeat 20 Skarmory."})
i18nTaskEs("neighbour_lunna", "Nidos de clavos",
	"Cada noche desaparecen clavos de los tejados de Lunna. Fermín ha seguido el rastro hasta la cripta del norte, donde los Skarmory hacen sus nidos. Derrota 20 Skarmory.")

i18nAdd("neighbour.eternia_start", "Anselmo, para servirte. Cincuenta años haciendo miel, y este es el primero sin un solo tarro. Los Fearow del sur han descubierto que mis abejas son dulces. ¿Podrías explicarles que no son un aperitivo?",
	"Anselmo, às ordens. Cinquenta anos fazendo mel, e este é o primeiro sem um único pote. Os Fearow do sul descobriram que as minhas abelhas são doces. Poderia explicar a eles que não são um petisco?",
	"Anselmo, at your service. Fifty years making honey, and this is the first without a single jar. The Fearow down south found out my bees are sweet. Could you explain to them they are not a snack?")
i18nAdd("neighbour.eternia_doing", "Vuelan alto, pero bajan en cuanto ven algo pequeño. La electricidad y las rocas les quitan las ganas.",
	"Voam alto, mas descem assim que veem algo pequeno. A eletricidade e as pedras tiram a vontade deles.",
	"They fly high, but swoop at anything small. Electricity and rocks make them think twice.")
i18nAdd("neighbour.eternia_done", "¡Escucha! ¿Lo oyes? Es el zumbido. Hacía un año que no dormía tan bien.",
	"Escute! Está ouvindo? É o zumbido. Fazia um ano que eu não dormia tão bem.",
	"Listen! Do you hear it? That is the buzzing. I had not slept this well in a year.")
i18nPhrase("Anselmo, apicultor", "Anselmo, apicultor", "Anselmo, the beekeeper")
i18nTask("neighbour_eternia",
	{"Mel para todos", "As abelhas de Anselmo não saem mais da colmeia: assim que aparecem, os Fearow as comem. Sem abelhas não há mel em Eternia. Derrote 20 Fearow nos campos do sul."},
	{"Honey for everyone", "The bees of Anselmo no longer leave the hive: the moment they peek out, the Fearow eat them. No bees, no honey in Eternia. Defeat 20 Fearow in the southern fields."})
i18nTaskEs("neighbour_eternia", "Miel para todos",
	"Las abejas de Anselmo ya no salen de la colmena: en cuanto asoman, los Fearow se las comen. Sin abejas no hay miel en Eternia. Derrota 20 Fearow en los campos del sur.")

i18nAdd("neighbour.nostrus_start", "Soy Ramiro, el electricista. Cada noche la ciudad se apaga a la misma hora. Busqué un cortocircuito una semana entera. ¿Sabes qué era? Doscientos Slowpoke echándose la siesta encima del cable. ¿Me los despiertas?",
	"Sou o Ramiro, o eletricista. Toda noite a cidade se apaga na mesma hora. Procurei um curto-circuito por uma semana inteira. Sabe o que era? Duzentos Slowpoke tirando uma soneca em cima do cabo. Você os acorda para mim?",
	"I am Ramiro, the electrician. Every night the city goes dark at the same time. I looked for a short circuit for a whole week. Know what it was? Two hundred Slowpoke napping on the cable. Will you wake them up for me?")
i18nAdd("neighbour.nostrus_doing", "Están en la playa, al sur, bajo el acantilado. No corras: ellos tampoco lo harán. Con la electricidad se espabilan enseguida.",
	"Estão na praia, ao sul, embaixo do penhasco. Não corra: eles também não vão correr. Com eletricidade despertam na hora.",
	"They are on the beach to the south, below the cliff. No need to run: neither will they. Electricity wakes them right up.")
i18nAdd("neighbour.nostrus_done", "Luz toda la noche. He puesto un cable viejo en la playa, conectado a nada, para que duerman. Están encantados.",
	"Luz a noite toda. Coloquei um cabo velho na praia, ligado a nada, para eles dormirem. Estão encantados.",
	"Lights all night long. I left an old cable on the beach, connected to nothing, for them to sleep on. They love it.")
i18nPhrase("Ramiro, electricista", "Ramiro, eletricista", "Ramiro, the electrician")
i18nTask("neighbour_nostrus",
	{"O apagão", "A luz de Nostrus chega por um cabo que atravessa o mar. É quente e macio, e os Slowpoke decidiram que é o melhor lugar para dormir. Derrote 30 entre Slowpoke e Slowbro na costa do sul."},
	{"The blackout", "Power reaches Nostrus through a cable across the sea. It is warm and soft, and the Slowpoke have decided it is the best place to sleep. Defeat 30 Slowpoke and Slowbro on the southern coast."})
i18nTaskEs("neighbour_nostrus", "El apagón",
	"La luz de Nostrus llega por un cable que cruza el mar. Es cálido y blando, y los Slowpoke han decidido que es el mejor sitio para dormir. Derrota 30 entre Slowpoke y Slowbro en la costa del sur.")

i18nAdd("neighbour.arcania_start", "Soy Irene, la que enciende las farolas. Veinticuatro tiene Arcania. Anoche encendí la última, me di la vuelta y solo quedaba esa. Ni viento ni fantasmas: un charco debajo de cada una. ¿A ti qué te dice eso?",
	"Sou a Irene, a que acende os lampiões. Arcania tem vinte e quatro. Ontem à noite acendi o último, me virei e só restava aquele. Nem vento nem fantasmas: uma poça embaixo de cada um. O que isso diz a você?",
	"I am Irene, I light the lamps. Arcania has twenty-four. Last night I lit the last one, turned around, and it was the only one left. No wind, no ghosts: a puddle under each one. What does that tell you?")
i18nAdd("neighbour.arcania_doing", "Son los Lombre. Salen del bosque del oeste cuando oscurece. Y hazme caso: no bajes a los túneles de la ciudad. Lo que vive ahí no apaga farolas.",
	"São os Lombre. Saem da floresta do oeste quando escurece. E me ouça: não desça aos túneis da cidade. O que mora lá não apaga lampiões.",
	"It is the Lombre. They come out of the western forest after dark. And trust me: do not go down into the tunnels under the city. What lives there does not bother with lamps.")
i18nAdd("neighbour.arcania_done", "Veinticuatro encendidas. Las he contado dos veces. La segunda me salieron veinticinco, pero prefiero no buscarla.",
	"Vinte e quatro acesos. Contei duas vezes. Na segunda deram vinte e cinco, mas prefiro não procurar.",
	"Twenty-four lit. I counted twice. The second time I got twenty-five, but I would rather not look for it.")
i18nPhrase("Irene, farolera", "Irene, acendedora de lampiões", "Irene, the lamplighter")
i18nTask("neighbour_arcania",
	{"Quem apaga os lampiões", "Irene acende os lampiões de Arcania ao anoitecer e alguém os apaga atrás dela. De manhã só encontra poças. Derrote 25 entre Lotad e Lombre na floresta do oeste."},
	{"Who puts out the lamps", "Irene lights the lamps of Arcania at dusk and someone puts them out behind her. In the morning all she finds are puddles. Defeat 25 Lotad and Lombre in the western forest."})
i18nTaskEs("neighbour_arcania", "Quién apaga las farolas",
	"Irene enciende las farolas de Arcania al anochecer y alguien las apaga detrás de ella. Por la mañana solo encuentra charcos. Derrota 25 entre Lotad y Lombre en el bosque del oeste.")

i18nTask("neighbours_all",
	{"Sete bons vizinhos", "Há sete cidades que não aparecem em nenhum folheto, e em todas alguém precisa de ajuda. Ajude os vizinhos de Eirian, Natturu, Snow, Lunna, Eternia, Nostrus e Arcania. Estão nos Centros Pokémon."},
	{"Seven good neighbours", "Seven towns never make it into any brochure, and in each one somebody needs a hand. Help the neighbours of Eirian, Natturu, Snow, Lunna, Eternia, Nostrus and Arcania. You will find them in their Pokémon Centers."})
i18nTaskEs("neighbours_all", "Siete buenos vecinos",
	"Hay siete ciudades que no salen en ningún folleto, y en todas alguien necesita una mano. Ayuda a los vecinos de Eirian, Natturu, Snow, Lunna, Eternia, Nostrus y Arcania. Los encontrarás en sus Centros Pokémon.")
