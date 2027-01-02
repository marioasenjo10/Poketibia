-- Textos de Nácara, la ciudad sumergida (lib/core/atlan.lua) y sus misiones. Orden: español, portugués, inglés.
i18nAdd("atlan.title_new", "LUGAR DESCUBIERTO", "LUGAR DESCOBERTO", "PLACE DISCOVERED")
i18nAdd("atlan.title_info", "La ciudad sumergida que nadie ha vuelto a encender", "A cidade submersa que ninguém voltou a acender", "The sunken city nobody ever lit again")
i18nAdd("atlan.dived", "Estás en el fondo del mar. Aquí puedes sacar a tu Pokémon. Para subir, camina hasta la cadena de burbujas.",
	"Você está no fundo do mar. Aqui pode soltar seu Pokémon. Para subir, caminhe até a corrente de bolhas.",
	"You are at the bottom of the sea. You can call out your Pokemon here. To go back up, walk into the chain of bubbles.")
i18nAdd("atlan.shore", "Sin un Pokémon que surfee a tu lado, la corriente te deja en la orilla.",
	"Sem um Pokémon que surfe ao seu lado, a corrente deixa você na margem.",
	"Without a surfing Pokemon beside you, the current washes you ashore.")
i18nAdd("atlan.diver_start", "Soy Coralia, buceadora. ¿Ves esa boya roja? Debajo hay luces, calles... ¡una ciudad entera! Surfea hasta una boya, úsala para bajar y busca la plaza. Abajo sí puedes sacar a tu Pokémon.",
	"Sou Coralia, mergulhadora. Está vendo aquela boia vermelha? Embaixo há luzes, ruas... uma cidade inteira! Surfe até uma boia, use-a para descer e procure a praça. Lá embaixo você pode soltar seu Pokémon.",
	"I'm Coralia, a diver. See that red buoy? There are lights down there, streets... a whole city! Surf to a buoy, use it to go down and look for the plaza. You can call out your Pokemon down there.")
i18nAdd("atlan.diver_calm", "¡La has visto! Nácara, la llamaban. Ahora la habitan los Pokémon del mar y no quieren visitas. Calma las aguas y podré seguir con mi mapa.",
	"Você a viu! Chamavam-na de Nácara. Agora os Pokémon do mar moram lá e não querem visitas. Acalme as águas e poderei continuar meu mapa.",
	"You saw it! They called it Nacara. Sea Pokemon live there now and they don't want visitors. Calm the waters and I can get on with my map.")
i18nAdd("atlan.diver_pearl", "Me falta el templo, al norte de la plaza. Las canciones de mi abuela hablaban de una perla que alumbraba la ciudad. ¿Seguirá allí?",
	"Falta o templo, ao norte da praça. As canções da minha avó falavam de uma pérola que iluminava a cidade. Será que ainda está lá?",
	"I'm still missing the temple, north of the plaza. My grandmother's songs told of a pearl that lit the whole city. Could it still be there?")
i18nAdd("atlan.diver_end", "Entonces las canciones eran verdad... Déjala donde está: una ciudad necesita al menos una luz encendida.",
	"Então as canções eram verdade... Deixe-a onde está: uma cidade precisa de pelo menos uma luz acesa.",
	"So the songs were true... Leave it where it is: a city needs at least one light on.")
i18nAdd("atlan.diver_bye", "Y respira hondo antes de bajar.", "E respire fundo antes de descer.", "And take a deep breath before you go down.")

i18nPhrase("Coralia, la buceadora", "Coralia, a mergulhadora", "Coralia, the diver")
i18nPhrase("Boya de Nacara", "Boia de Nácara", "Nacara buoy")
i18nPhraseEs("Boya de Nacara", "Boya de Nácara")
i18nPhrase("Nacara", "Nácara", "Nacara")
i18nPhraseEs("Nacara", "Nácara")
i18nPhrase("Templo de Nacara", "Templo de Nácara", "Nacara temple")
i18nPhraseEs("Templo de Nacara", "Templo de Nácara")

i18nItem("ruined wall", "muro en ruinas", "muro em ruínas")
i18nItem("marble column", "columna de mármol", "coluna de mármore")
i18nItem("fallen column", "columna caída", "coluna caída")
i18nItem("coral", "coral", "coral")
i18nItem("small coral", "coral pequeño", "coral pequeno")
i18nItem("glowing coral", "coral luminoso", "coral luminoso")
i18nItem("giant clam", "almeja gigante", "ostra gigante")
i18nItem("pearl monument", "monumento de la perla", "monumento da pérola")
i18nItem("buoy chain", "cadena de la boya", "corrente da boia")

i18nTask("atlan_enter",
	{"Luzes sob as boias", "Na costa oeste de Saffron City, Coralia viu luzes no fundo do mar. Surfe até uma boia vermelha, use-a para descer e encontre a praça de Nácara, a cidade submersa."},
	{"Lights under the buoys", "On the west coast of Saffron City, Coralia has seen lights on the sea floor. Surf to a red buoy, use it to go down and find the plaza of Nacara, the sunken city."})
i18nTaskEs("atlan_enter", "Luces bajo las boyas",
	"En la costa oeste de Ciudad Azafrán, Coralia ha visto luces en el fondo del mar. Surfea hasta una boya roja, úsala para bajar y encuentra la plaza de Nácara, la ciudad sumergida.")
i18nTask("atlan_calm",
	{"Águas agitadas", "Os Pokémon que se mudaram para Nácara não querem visitas. Derrote 30 entre Gyarados, Blastoise, Qwilfish e Golduck no fundo do mar."},
	{"Troubled waters", "The Pokemon that moved into Nacara don't want visitors. Defeat 30 Gyarados, Blastoise, Qwilfish and Golduck on the sea floor."})
i18nTaskEs("atlan_calm", "Aguas revueltas",
	"Los Pokémon que se mudaron a Nácara no quieren visitas. Derrota 30 entre Gyarados, Blastoise, Qwilfish y Golduck en el fondo del mar.")
i18nTask("atlan_pearl",
	{"A pérola do templo", "Ao norte da praça de Nácara ainda há um templo de pé. Dizem que dentro existe uma ostra gigante com a pérola que iluminava a cidade. Encontre-a."},
	{"The temple pearl", "North of Nacara's plaza a temple still stands. They say there is a giant clam inside with the pearl that once lit the city. Find it."})
i18nTaskEs("atlan_pearl", "La perla del templo",
	"Al norte de la plaza de Nácara sigue en pie un templo. Dicen que dentro hay una almeja gigante con la perla que iluminaba la ciudad. Encuéntrala.")
