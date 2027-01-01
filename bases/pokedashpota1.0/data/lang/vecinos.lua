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
i18nAdd("neighbour.snow_doing", "Hay una bandada en el hielo del sur, al pie de la montaña. Abrígate: aquí hasta los sellos se congelan.",
	"Há um bando no gelo do sul, ao pé da montanha. Agasalhe-se: aqui até os selos congelam.",
	"There is a flock on the ice to the south, at the foot of the mountain. Wrap up: even the stamps freeze here.")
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
i18nAdd("neighbour.eternia_doing", "Vuelan alto, pero bajan en cuanto ven algo pequeño. La electricidad y las rocas les quitan las ganas. Cuidado al este: van con Victreebel, y esos no avisan.",
	"Voam alto, mas descem assim que veem algo pequeno. A eletricidade e as pedras tiram a vontade deles. Cuidado a leste: andam com Victreebel, e esses não avisam.",
	"They fly high, but swoop at anything small. Electricity and rocks make them think twice. Careful to the east: they fly with Victreebel, and those give no warning.")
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
i18nAdd("neighbour.nostrus_doing", "Están en la playa, al sur, bajo el acantilado. No corras: ellos tampoco lo harán. Con la electricidad se espabilan enseguida. Y si te quedas sin ellos, en la costa del norte hay muchos más.",
	"Estão na praia, ao sul, embaixo do penhasco. Não corra: eles também não vão correr. Com eletricidade despertam na hora. E se acabarem, na costa do norte há muitos mais.",
	"They are on the beach to the south, below the cliff. No need to run: neither will they. Electricity wakes them right up. If you run out, there are many more on the northern coast.")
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

-- Johto
i18nAdd("neighbour.cherrygrove_start", "Soy Marisol, la joyera. Vendo perlas, o eso ponía en el cartel: hoy solo me quedan los estuches. Y fuera hay unos Grumpig muy elegantes. ¿Coincidencia? No lo creo.",
	"Sou a Marisol, a joalheira. Vendo pérolas, ou era isso que dizia a placa: hoje só me restam os estojos. E lá fora há uns Grumpig muito elegantes. Coincidência? Não acredito.",
	"I am Marisol, the jeweller. I sell pearls, or so the sign said: all I have left today are the boxes. And outside there are some very elegant Grumpig. Coincidence? I think not.")
i18nAdd("neighbour.cherrygrove_doing", "Bailan para marearte. No les mires los pies: mírales la frente.",
	"Eles dançam para deixar você tonto. Não olhe para os pés: olhe para a testa.",
	"They dance to make you dizzy. Do not watch their feet: watch their foreheads.")
i18nAdd("neighbour.cherrygrove_done", "Recuperadas todas menos una. Esa se la he dejado al más pequeño, que no paraba de llorar. Le queda mejor que a mí.",
	"Recuperei todas menos uma. Essa eu deixei com o menorzinho, que não parava de chorar. Fica melhor nele do que em mim.",
	"I got them all back but one. I let the smallest keep it: he would not stop crying. It suits him better than me.")
i18nPhrase("Marisol, joyera", "Marisol, joalheira", "Marisol, the jeweller")
i18nTask("neighbour_cherrygrove",
	{"Pérolas emprestadas", "Os Grumpig usam pérolas negras na testa, e em Cherrygrove City toda semana falta uma na vitrine da Marisol. Derrote 15 Grumpig ao redor da cidade."},
	{"Borrowed pearls", "Grumpig wear black pearls on their foreheads, and every week one goes missing from the window of Marisol's shop in Cherrygrove City. Defeat 15 Grumpig around town."})
i18nTaskEs("neighbour_cherrygrove", "Perlas prestadas",
	"Los Grumpig llevan perlas negras en la frente, y en Ciudad Cerezo cada semana falta una del escaparate de Marisol. Derrota 15 Grumpig alrededor de la ciudad.")

i18nAdd("neighbour.azalea_start", "Me llamo Ja... ja... ¡JACINTO! Perdona. Son las pelusas de los Jumpluff. Entran por la ventana, por la puerta y por la taza del café. Haz algo, te lo pido por mi na... na... ¡nariz!",
	"Eu me chamo Ja... Ja... JACINTO! Desculpe. É a penugem dos Jumpluff. Entra pela janela, pela porta e pela xícara de café. Faça alguma coisa, eu peço pelo meu na... na... nariz!",
	"My name is Ja... ja... JACINTO! Sorry. It is the Jumpluff fluff. It comes in through the window, the door and my coffee cup. Do something, I beg you, for my no... no... nose!")
i18nAdd("neighbour.azalea_doing", "Ve con el viento de cara, que si no te las tragas. El fuego va de maravilla, pero lejos de mi casa.",
	"Vá contra o vento, senão você engole tudo. O fogo funciona muito bem, mas longe da minha casa.",
	"Keep the wind in your face or you will swallow them. Fire works wonders, but keep it away from my house.")
i18nAdd("neighbour.azalea_done", "¡Respiro! Huele a hierba, a lluvia... y a café quemado, que me lo he dejado en el fuego.",
	"Respiro! Cheira a grama, a chuva... e a café queimado, que deixei no fogo.",
	"I can breathe! It smells of grass, of rain... and of burnt coffee. I left it on the stove.")
i18nPhrase("Jacinto, cartero jubilado", "Jacinto, carteiro aposentado", "Jacinto, the retired postman")
i18nTask("neighbour_azalea",
	{"Atchim!", "A penugem dos Jumpluff cobre Azalea Town e Jacinto espirra há um mês. Derrote 25 Jumpluff a sudeste da cidade antes que ele perca o bigode."},
	{"Achoo!", "Jumpluff fluff is covering Azalea Town and Jacinto has been sneezing for a month. Defeat 25 Jumpluff southeast of town before he loses his moustache."})
i18nTaskEs("neighbour_azalea", "¡Achís!",
	"Las pelusas de los Jumpluff cubren Pueblo Azalea y Jacinto lleva un mes estornudando. Derrota 25 Jumpluff al sureste del pueblo antes de que pierda el bigote.")

i18nAdd("neighbour.goldenrod_start", "Soy Olga, la del tercero. En esta ciudad hay un millón de personas y ninguna sube a tomar café. He pensado en un Buneary. Dicen que tienen carácter y que, si no les caes bien, te lo dicen con la oreja. ¿Me traes uno a ver qué tal?",
	"Sou a Olga, do terceiro andar. Nesta cidade há um milhão de pessoas e nenhuma sobe para tomar café. Pensei num Buneary. Dizem que têm personalidade e que, se não gostam de você, avisam com a orelha. Você me traz um para ver como é?",
	"I am Olga, from the third floor. There are a million people in this city and not one comes up for coffee. I thought of a Buneary. They say they have character, and that if they do not like you, they tell you with an ear. Could you bring me one, to see how it goes?")
i18nAdd("neighbour.goldenrod_doing", "Andan al noreste, donde empieza la hierba. Cuidado con las orejas: pegan más de lo que parece.",
	"Ficam a nordeste, onde começa a grama. Cuidado com as orelhas: batem mais forte do que parece.",
	"They roam to the northeast, where the grass begins. Mind the ears: they hit harder than they look.")
i18nAdd("neighbour.goldenrod_done", "Estuvo una hora en el sofá, tiró un jarrón y se durmió encima de la factura de la luz. Ha sido la mejor tarde del año. Vuelve cuando quieras, y tráelo.",
	"Ficou uma hora no sofá, derrubou um vaso e dormiu em cima da conta de luz. Foi a melhor tarde do ano. Volte quando quiser, e traga-o.",
	"It spent an hour on the sofa, knocked over a vase and fell asleep on the electricity bill. Best afternoon of the year. Come back any time, and bring it along.")
i18nPhrase("Olga, la del tercer piso", "Olga, a do terceiro andar", "Olga, from the third floor")
i18nTask("neighbour_goldenrod",
	{"Procura-se companhia", "Olga mora sozinha num terceiro andar em Goldenrod City e quer saber se um Buneary se acostumaria à cidade. Capture um a nordeste e leve-o para uma visita."},
	{"Company wanted", "Olga lives alone on a third floor in Goldenrod City and wonders whether a Buneary could get used to the city. Catch one to the northeast and bring it for a visit."})
i18nTaskEs("neighbour_goldenrod", "Se busca compañía",
	"Olga vive sola en un tercer piso de Ciudad Trigal y quiere saber si un Buneary se acostumbraría a la ciudad. Captura uno al noreste y llévalo de visita.")

i18nAdd("neighbour.ecruteak_start", "Arno, jardinero. Cuido arces de trescientos años, y este otoño se me secan. Fui a ver el arroyo: no hay arroyo. Hay una presa con tres pisos y balcón. Los Bibarel trabajan bien, eso hay que reconocerlo.",
	"Arno, jardineiro. Cuido de bordos de trezentos anos, e neste outono estão secando. Fui ver o riacho: não há riacho. Há uma represa de três andares com sacada. Os Bibarel trabalham bem, isso é preciso reconhecer.",
	"Arno, gardener. I look after maples three hundred years old, and this autumn they are drying out. I went to see the stream: there is no stream. There is a dam, three storeys tall, with a balcony. The Bibarel do good work, I will give them that.")
i18nAdd("neighbour.ecruteak_doing", "Están al este, por el agua. La planta y la electricidad se les dan fatal.",
	"Ficam a leste, perto da água. Planta e eletricidade são péssimas para eles.",
	"They are to the east, by the water. Grass and electricity are bad news for them.")
i18nAdd("neighbour.ecruteak_done", "El estanque está lleno y los arces, rojos. He dejado la planta baja de la presa: les ha quedado muy bonita.",
	"O lago está cheio e os bordos, vermelhos. Deixei o térreo da represa: ficou muito bonito.",
	"The pond is full and the maples are red. I left the ground floor of the dam standing: it turned out lovely.")
i18nPhrase("Arno, jardinero", "Arno, jardineiro", "Arno, the gardener")
i18nTask("neighbour_ecruteak",
	{"O lago seco", "O lago de Ecruteak City baixa um palmo toda noite. Rio acima, os Bibarel estão construindo a represa da vida deles. Derrote 25 Bibarel a leste da cidade."},
	{"The dry pond", "The pond in Ecruteak City drops a hand every night. Upstream, the Bibarel are building the dam of a lifetime. Defeat 25 Bibarel east of town."})
i18nTaskEs("neighbour_ecruteak", "El estanque seco",
	"El estanque de Ciudad Iris baja un palmo cada noche. Río arriba, los Bibarel están construyendo la presa de su vida. Derrota 25 Bibarel al este de la ciudad.")

i18nAdd("neighbour.cianwood_start", "Lidia, la boticaria. No estoy loca, pero ayer le dije buenos días a la pared y la pared me devolvió el saludo. Tiene una raya roja y le gusta la menta. Si me traes uno, me quedo más tranquila.",
	"Lidia, a boticária. Não estou louca, mas ontem eu disse bom dia para a parede e a parede me respondeu. Tem uma listra vermelha e gosta de menta. Se me trouxer um, fico mais tranquila.",
	"Lidia, the apothecary. I am not mad, but yesterday I said good morning to the wall and the wall said it back. It has a red stripe and it likes mint. If you bring me one, I will rest easier.")
i18nAdd("neighbour.cianwood_doing", "Cruza el mar hacia el este. Y no busques un Pokémon: busca una raya.",
	"Atravesse o mar para o leste. E não procure um Pokémon: procure uma listra.",
	"Cross the sea to the east. And do not look for a Pokémon: look for a stripe.")
i18nAdd("neighbour.cianwood_done", "¡Lo sabía! Le he puesto un platito con mentas junto a la puerta. Ahora desaparecen las mentas, pero me deja conchas a cambio.",
	"Eu sabia! Coloquei um pratinho com mentas perto da porta. Agora as mentas somem, mas ele me deixa conchas em troca.",
	"I knew it! I put out a little dish of mints by the door. Now the mints vanish, but it leaves me seashells in return.")
i18nPhrase("Lidia, boticaria", "Lidia, boticária", "Lidia, the apothecary")
i18nTask("neighbour_cianwood",
	{"Alguém que não se vê", "Na botica da Lidia somem as pastilhas de menta e nunca há ninguém. Só uma listra vermelha que se move pela parede. Capture um Kecleon a leste de Cianwood City para provar que não é imaginação."},
	{"Someone unseen", "Mint pastilles vanish from Lidia's shop and there is never anyone there. Just a red stripe moving along the wall. Catch a Kecleon east of Cianwood City to prove she is not imagining it."})
i18nTaskEs("neighbour_cianwood", "Alguien que no se ve",
	"En la botica de Lidia desaparecen las pastillas de menta y nunca hay nadie. Solo una raya roja que se mueve por la pared. Captura un Kecleon al este de Ciudad Orquídea para demostrar que no son imaginaciones.")

i18nAdd("neighbour.olivine_start", "Noa, pescadora. Me levanto a las cuatro, y no es que madrugue: es que no me he dormido. Ayer pesqué una bota y le di las buenas noches. ¿Hablas tú con esas ranas? Lleva un Pokémon psíquico, que son venenosas.",
	"Noa, pescadora. Levanto às quatro, e não é que eu madrugue: é que não dormi. Ontem pesquei uma bota e dei boa-noite a ela. Você fala com essas rãs? Leve um Pokémon psíquico, que elas são venenosas.",
	"Noa, fisherwoman. I get up at four, and it is not that I rise early: I never fell asleep. Yesterday I caught a boot and wished it good night. Will you talk to those frogs? Take a Psychic type: they are poisonous.")
i18nAdd("neighbour.olivine_doing", "Se oyen desde aquí, al noreste. Un psíquico las calla enseguida.",
	"Dá para ouvir daqui, a nordeste. Um psíquico cala todas na hora.",
	"You can hear them from here, to the northeast. A Psychic type shuts them up at once.")
i18nAdd("neighbour.olivine_done", "He dormido nueve horas y he pescado un pez de verdad. Creo que se llama Noa también. Lo he devuelto al agua.",
	"Dormi nove horas e pesquei um peixe de verdade. Acho que também se chama Noa. Eu o devolvi à água.",
	"I slept nine hours and caught an actual fish. I think its name is Noa too. I put it back.")
i18nPhrase("Noa, pescadora", "Noa, pescadora", "Noa, the fisherwoman")
i18nTask("neighbour_olivine",
	{"Concerto de rãs", "Toda noite os Toxicroak coaxam até o amanhecer a nordeste de Olivine City. Os pescadores saem para o mar dormindo. Derrote 25 Toxicroak para que o porto possa descansar."},
	{"Frog concert", "Every night the Toxicroak croak until dawn northeast of Olivine City. The fishermen sail out asleep. Defeat 25 Toxicroak so the harbour can get some rest."})
i18nTaskEs("neighbour_olivine", "Concierto de ranas",
	"Cada noche los Toxicroak croan hasta el amanecer al noreste de Ciudad Olivo. Los pescadores salen al mar dormidos. Derrota 25 Toxicroak para que el puerto pueda descansar.")

i18nAdd("neighbour.mahogany_start", "Elías, lo arreglo todo. O lo arreglaba. Hoy me han traído una nevera que canta, un horno que da la hora y una lavadora que solo lava calcetines izquierdos. No están rotos: están habitados.",
	"Elías, conserto de tudo. Ou consertava. Hoje me trouxeram uma geladeira que canta, um forno que dá as horas e uma máquina que só lava meias do pé esquerdo. Não estão quebrados: estão habitados.",
	"Elías, I fix everything. Or I used to. Today they brought me a fridge that sings, an oven that tells the time and a washing machine that only washes left socks. They are not broken: they are inhabited.")
i18nAdd("neighbour.mahogany_doing", "Salen del sur, donde la hierba chisporrotea. Un Pokémon de tierra no les sirve: flotan. Prueba con uno siniestro o fantasma.",
	"Vêm do sul, onde a grama faísca. Um Pokémon de terra não adianta: eles flutuam. Tente um sombrio ou fantasma.",
	"They come from the south, where the grass crackles. A Ground type is no use: they float. Try a Dark or Ghost type.")
i18nAdd("neighbour.mahogany_done", "Todo vuelve a funcionar. La nevera sigue cantando, pero ahora afina. Su dueña no quiere que la toque.",
	"Tudo voltou a funcionar. A geladeira continua cantando, mas agora afina. A dona não quer que eu mexa nela.",
	"Everything works again. The fridge still sings, but in tune now. Its owner will not let me touch it.")
i18nPhrase("Elias, reparatodo", "Elías, faz-tudo", "Elías, the repairman")
i18nPhraseEs("Elias, reparatodo", "Elías, reparatodo")
i18nTask("neighbour_mahogany",
	{"A geladeira canta", "Em Mahogany Town os eletrodomésticos fazem o que querem: são os Rotom, que entram neles. Derrote 15 Rotom ao sul da cidade para que Elías possa fechar a oficina na hora certa."},
	{"The fridge sings", "In Mahogany Town the appliances do as they please: it is the Rotom, climbing inside. Defeat 15 Rotom south of town so Elías can close his workshop on time."})
i18nTaskEs("neighbour_mahogany", "La nevera canta",
	"En Ciudad Caoba los electrodomésticos hacen lo que quieren: son los Rotom, que se meten dentro. Derrota 15 Rotom al sur de la ciudad para que Elías pueda cerrar el taller a su hora.")

i18nAdd("neighbour.blackthorn_start", "Bastián, pintor de fachadas. Once veces he pintado la misma pared. Once. Y cada mañana, huellas verdes. Lo peor es que quedan bien. Tráeme al culpable, que no le voy a reñir: quiero contratarlo.",
	"Bastián, pintor de fachadas. Onze vezes pintei a mesma parede. Onze. E toda manhã, pegadas verdes. O pior é que ficam boas. Traga o culpado, não vou brigar com ele: quero contratá-lo.",
	"Bastián, house painter. Eleven times I have painted the same wall. Eleven. And every morning, green paw prints. The worst part is that they look good. Bring me the culprit. I will not scold him: I want to hire him.")
i18nAdd("neighbour.blackthorn_doing", "Está al este, entre rocas. Si te pinta la espalda, es que le caes bien.",
	"Está a leste, entre as rochas. Se pintar as suas costas, é porque gostou de você.",
	"He is to the east, among the rocks. If he paints your back, it means he likes you.")
i18nAdd("neighbour.blackthorn_done", "Socios. Yo pongo el blanco y él, las ideas. Ya tenemos lista de espera.",
	"Sócios. Eu entro com o branco e ele, com as ideias. Já temos lista de espera.",
	"Partners. I bring the white and he brings the ideas. We already have a waiting list.")
i18nPhrase("Bastian, pintor de fachadas", "Bastián, pintor de fachadas", "Bastián, the house painter")
i18nPhraseEs("Bastian, pintor de fachadas", "Bastián, pintor de fachadas")
i18nTask("neighbour_blackthorn",
	{"Pichações", "Bastián pinta de branco uma fachada de Blackthorn City e no dia seguinte ela amanhece cheia de pegadas verdes. Capture um Smeargle a leste da cidade: ele quer conhecer o artista."},
	{"Graffiti", "Bastián paints a wall white in Blackthorn City and by morning it is covered in green paw prints. Catch a Smeargle east of town: he wants to meet the artist."})
i18nTaskEs("neighbour_blackthorn", "Pintadas",
	"Bastián pinta de blanco una fachada de Ciudad Endrino y al día siguiente amanece llena de huellas verdes. Captura un Smeargle al este de la ciudad: quiere conocer al artista.")

i18nTask("neighbours_johto",
	{"A volta a Johto em oito favores", "Elm diz que Johto não se conhece pelos ginásios, e sim pelas pessoas. Ajude os vizinhos de Cherrygrove, Azalea, Goldenrod, Ecruteak, Cianwood, Olivine, Mahogany e Blackthorn. Estão nos Centros Pokémon."},
	{"Around Johto in eight favours", "Elm says you get to know Johto not through its gyms, but through its people. Help the neighbours of Cherrygrove, Azalea, Goldenrod, Ecruteak, Cianwood, Olivine, Mahogany and Blackthorn. You will find them in their Pokémon Centers."})
i18nTaskEs("neighbours_johto", "La vuelta a Johto en ocho favores",
	"Elm dice que Johto no se conoce por sus gimnasios, sino por su gente. Ayuda a los vecinos de Ciudad Cerezo, Pueblo Azalea, Ciudad Trigal, Ciudad Iris, Ciudad Orquídea, Ciudad Olivo, Ciudad Caoba y Ciudad Endrino. Los encontrarás en sus Centros Pokémon.")
