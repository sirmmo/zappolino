# Historical note: the bucket, the border, the legend

The text of the game's "Riferimento storico / Historical note" page (src/game/reference.gd, from
the title menu and the pause menu), in Italian and English, with its sources, the points where
the sources disagree, and what the schematic map is drawn from. It goes beyond docs/HISTORY.md
(the battle and the bucket) to the old frontier between Lombard Modena and Byzantine Bologna,
and is explicit about what is fact and what is a reading.

How it was made: every statement comes from a page that was opened and read (Treccani's
Dizionario Biografico and Enciclopedia Italiana, Italian and English Wikipedia and the works they
cite where those could be opened, the Comune di Modena, the Archivio di Stato di Modena, Igor
Santos Salazar's Bologna doctoral thesis on the Persiceto frontier, Paul the Deacon and Tassoni on
Wikisource). Pages that refused automated reading (Lazzari 2006 on Reti Medievali, Bertacchini
2017, and others) are not cited. Quotations of the poem are copied from Wikisource's text of the
1930 Laterza edition (public domain), with canto and stanza. If the text changes, change
src/game/reference.gd with it (tests/test_reference.gd checks both languages and the citations).

## Italiano: La secchia, il confine, la leggenda

### Una secchia, non una guerra

*La secchia rapita* di Alessandro Tassoni è un poema eroicomico in dodici canti di ottave [2][3]. Uscì a Parigi nel 1622 sotto falso nome; poi a Roma nel 1624, con il falso luogo di stampa «Ronciglione»; l'ultima edizione curata dall'autore è Venezia 1630 [2].

È un poema, non una cronaca: Tassoni usa storia e cronologia «con tutta libertà» [3]. Fonde la guerra del 1249 (la Fossalta, la cattura di re Enzo) con quella del 1325 (Zappolino, la secchia) [2]. Nel poema è la secchia a scatenare la guerra: Bologna la reclama due volte, invano (canto II, argomento). Poi si muove l'Olimpo: la Fama fa sapere «al re Giove» i mali «che d'una secchia era per trar la sorte» (II, 28, vv. 3-4) [1]. Venere appare in sogno a Enzo, re di Sardegna (III, 1-2), e Federico II gli scrive da Spira (III, 7) [1]. Ma Federico era morto da quasi un secolo [3]; il vero Enzo, catturato alla Fossalta nel 1249, morì prigioniero a Bologna nel 1272 [9][10]. La pace finale lascia «ai modanesi / la secchia e 'l re de' sardi ai bolognesi» (XII, 77) [1]. La scorreria del poema avviene in primavera, «la stagion novella» (I, 7); la battaglia vera fu a novembre. E nel testo non compaiono mai né Passerino Bonacolsi né Zappolino.

### La battaglia vera

Il 15 novembre 1325 [6][7] i ghibellini di Modena sconfissero a Zappolino, sulle colline a ovest di Bologna, un esercito guelfo bolognese molto più numeroso (una voce Treccani dice 25 novembre [8]). Li guidava Passerino Bonacolsi, signore di Mantova [6]; la Treccani dà il comando a Rinaldo d'Este [7]. Passerino era signore di Modena dal 1312: i modenesi lo avevano chiamato «davanti al pericolo di un'occupazione bolognese» [8]. Con lui c'erano contingenti viscontei, estensi e mantovani [7]. Wikipedia stima 30.000 fanti e 2.500 cavalieri bolognesi contro 5.000 fanti e 2.800 cavalieri modenesi [6].

Lo scontro durò un paio d'ore e finì in fuga [6]. I vincitori corsero palii per scherno sotto le mura di Bologna: quattro per Wikipedia [6], tre per la Treccani [7]. Poi tornarono a casa con una secchia di legno, presa a un pozzo fuori porta San Felice [6], «fin dentro la porta» [7] o in via San Felice [4]: le fonti non concordano. La Treccani la lega a Zappolino solo «a quanto pare» [7]. Nel gennaio 1326 la pace restituì a Bologna i castelli perduti [6].

L'originale della secchia è nel Palazzo Comunale di Modena, nel Camerino dei Confirmati; una copia sta nella torre Ghirlandina [4][5].

### Il confine antico

Dopo l'invasione longobarda l'Italia si divise in *Longobardia* e *Romania*, le terre rimaste ai Bizantini: da qui il nome Romagna [13]. L'Esarcato di Ravenna arrivava a ovest fino al Panaro [14]. Bologna dipendeva da Ravenna [11]. Il territorio di Modena fu teatro di guerra fra «i Greci da Bologna e i Longobardi da Reggio» [12]. Per lo storico Igor Santos Salazar, re Rotari prese Modena per sempre nel 643, e la frontiera restò sull'antico Scoltenna, l'attuale Panaro, fino al 727 [15].

Nel 727-728 Liutprando la superò [14][28]. Paolo Diacono elenca i «castra Emiliae, Feronianum et Montembellium, Buxeta et Persiceta» e poi Bologna (VI, 49) [26]. Per il *Liber Pontificalis* quei castelli «se tradiderunt», si arresero da sé [15]. Liutprando fondò anche Cittanova, a ovest di Modena [12]. Nel 752 nacque l'abbazia di Nonantola, nella fascia del vecchio confine [27].

Nel 774 Carlo Magno prese il regno longobardo; Bologna era ancora longobarda [17]. Le donazioni di Pipino e di Carlo promettevano al papa l'Esarcato, ma il loro testo è «molto dubbio» [13][18]. Bologna visse poi una «doppia soggezione», a Ravenna e a Roma [11], e solo nel 1278 giurò fedeltà al papa [17].

Le differenze esistevano. Il diritto longobardo era «personale», legato al popolo [21]; l'Esarcato era retto con «leggi, lingua e costumi romano-bizantini» [20]; lo Studio di Bologna nacque imparentato con la scuola giuridica di Ravenna [11]. Ma la Chiesa non divideva: le diocesi di Bologna e di Modena dipesero entrambe da Ravenna fin dal V secolo [19]. Il nome restò: Dante chiama Romagna la terra «tra 'l Po e 'l monte e la marina e 'l Reno» e, piangendo i «Romagnuoli», nomina Bologna (*Purg.* XIV, 92-100) [23].

### Una lettura, non una prova

Molti leggono la rivalità come figlia di quel confine. Per l'Archivio di Stato di Modena la vecchia fascia di frontiera lungo il Panaro «ha anche influito» sul confine fra le province di oggi [22]. Già nel 969 Ottone I decise una lite sui confini fra le diocesi delle due città, lite «rinnovata nei secoli successivi» [12]. E Monteveglio, che fu una difesa bizantina fra Samoggia e Panaro [16], è a pochi chilometri da Zappolino [6].

Ma una linea dritta dall'VIII al XIV secolo è un'interpretazione. Santos Salazar descrive una frontiera «labile», che separava «due differenti lealtà», non due mondi [15]. Dopo il 774 Persiceto finì sotto la contea modenese di Cittanova [16]. Modena entrò nel 1168 nella Lega Lombarda, come Bologna, e la rivalità fu «un po' quietata» [12][25]. Dal 1226 Modena stette con l'Impero, scelta «fatale» per la Treccani proprio per i contrasti con Bologna [12]: la rivalità prima, l'etichetta dopo. Dopo la Fossalta Modena divenne guelfa e nel 1288 si diede al guelfo Obizzo d'Este [12]. Gli Este, «guelfi per antica tradizione», nel 1325 stavano coi ghibellini [7]. Fulcieri da Calboli, capitano del popolo di Bologna nel 1325, era stato podestà di Modena nel 1306 [24]. A Zappolino c'erano esuli bolognesi con Modena ed esuli modenesi con Bologna [6]. Il confine è reale; la rivalità millenaria è un racconto. Bello, ma resta una lettura.

### Fonti

1. A. Tassoni, *La secchia rapita*, a cura di G. Rossi, Bari 1930, Wikisource: https://it.wikisource.org/wiki/La_secchia_rapita_(1930)
2. A. Lazzarini, «Tassoni, Alessandro», *Dizionario Biografico degli Italiani* 95 (2019): https://www.treccani.it/enciclopedia/alessandro-tassoni_(Dizionario-Biografico)/
3. L. Fassò, «Tassoni, Alessandro», *Enciclopedia Italiana* (1937): https://www.treccani.it/enciclopedia/alessandro-tassoni_(Enciclopedia-Italiana)/
4. Comune di Modena, «La Secchia Rapita»: https://salestoriche.unesco.modena.it/camerino-dei-confirmati/la-secchia-rapita/
5. Comune di Modena, «Sala della Secchia Rapita» (Ghirlandina): https://archiviopatrimoniomondiale.comune.modena.it/it/organizza-la-tua-visita/link-ghirlandina/sala-della-secchia-rapita
6. Wikipedia, «Battaglia di Zappolino»: https://it.wikipedia.org/wiki/Battaglia_di_Zappolino
7. P. Bertolini, «Este, Rinaldo d'», DBI 43 (1993): https://www.treccani.it/enciclopedia/rinaldo-d-este_(Dizionario-Biografico)/
8. I. Walter, «Bonacolsi, Rainaldo, detto Passerino», DBI 11 (1969): https://www.treccani.it/enciclopedia/bonacolsi-rainaldo-detto-passerino_(Dizionario-Biografico)/
9. Wikipedia, «Battle of Fossalta» (cita P. Grillo, *Federico II*, 2023): https://en.wikipedia.org/wiki/Battle_of_Fossalta; «Battaglia di Fossalta»: https://it.wikipedia.org/wiki/Battaglia_di_Fossalta
10. Wikipedia, «Enzo of Sardinia»: https://en.wikipedia.org/wiki/Enzo_of_Sardinia
11. «Bologna», *Enciclopedia Italiana* (1930): https://www.treccani.it/enciclopedia/bologna_(Enciclopedia-Italiana)/
12. «Modena», *Enciclopedia Italiana* (1934): https://www.treccani.it/enciclopedia/modena_(Enciclopedia-Italiana)/
13. «Romagna», *Enciclopedia Italiana* (1936): https://www.treccani.it/enciclopedia/romagna_(Enciclopedia-Italiana)/
14. Wikipedia, «Esarcato d'Italia» (cita G. Ravegnani, *I Bizantini in Italia*, 2004, e il *Liber Pontificalis*): https://it.wikipedia.org/wiki/Esarcato_d%27Italia
15. I. Santos Salazar, *Potere centrale e comunità locali nell'Emilia orientale… Il territorio di Persiceta (500-1000)*, tesi di dottorato, Università di Bologna, XVIII ciclo: https://amsdottorato.unibo.it/id/eprint/248/1/tesi.pdf
16. Wikipedia, «Ducato di Persiceto» (cita I. Santos Salazar, *Una terra contesa*, 2011): https://it.wikipedia.org/wiki/Ducato_di_Persiceto; «Monteveglio»: https://it.wikipedia.org/wiki/Monteveglio
17. Wikipedia, «Storia di Bologna»: https://it.wikipedia.org/wiki/Storia_di_Bologna
18. Wikipedia, «Promissio Carisiaca»: https://it.wikipedia.org/wiki/Promissio_Carisiaca; «Donation of Pepin»: https://en.wikipedia.org/wiki/Donation_of_Pepin
19. Wikipedia, «Arcidiocesi di Bologna»: https://it.wikipedia.org/wiki/Arcidiocesi_di_Bologna; «Arcidiocesi di Modena-Nonantola»: https://it.wikipedia.org/wiki/Arcidiocesi_di_Modena-Nonantola
20. Wikipedia, «Romagna»: https://it.wikipedia.org/wiki/Romagna; https://en.wikipedia.org/wiki/Romagna
21. Wikipedia, «Diritto longobardo»: https://it.wikipedia.org/wiki/Diritto_longobardo
22. Archivio di Stato di Modena, locandina «Archivio e territorio» (ANAI, 2016): https://anai.org/webarchiving/new.archivisti2016.it/sito/19-marzo/item/download/Archivisti2016_ASMO-Locandina.pdf%3b
23. Dante, *Purgatorio* XIV, Wikisource: https://it.wikisource.org/wiki/Divina_Commedia/Purgatorio/Canto_XIV
24. A. Vasina, «Calboli, Fulcieri da», DBI 16 (1973): https://www.treccani.it/enciclopedia/fulcieri-da-calboli_(Dizionario-Biografico)/
25. Wikipedia, «Lega Lombarda»: https://it.wikipedia.org/wiki/Lega_Lombarda
26. Paolo Diacono, *Historia Langobardorum* VI, 49, Wikisource (latino): https://la.wikisource.org/wiki/Historia_Langobardorum/Liber_VI
27. Wikipedia, «Abbazia di Nonantola»: https://it.wikipedia.org/wiki/Abbazia_di_Nonantola
28. Wikipedia, «Liutprando»: https://it.wikipedia.org/wiki/Liutprando; «Liutprand, King of the Lombards»: https://en.wikipedia.org/wiki/Liutprand,_King_of_the_Lombards

## English: The bucket, the border, the legend

### A bucket, not a war

Alessandro Tassoni's *La secchia rapita* (*The Stolen Bucket*) is a mock-heroic poem in twelve cantos of ottava rima [2][3]. It first appeared in Paris in 1622 under a false name, then in Rome in 1624 with the false imprint "Ronciglione"; the last edition Tassoni oversaw is Venice, 1630 [2].

It is a poem, not a chronicle: Tassoni treats history and chronology "with complete freedom" [3]. He fuses the war of 1249 (Fossalta, the capture of King Enzo) with the war of 1325 (Zappolino, the bucket) [2]. In the poem the bucket starts the war: Bologna asks for it back twice, in vain (canto II, argument). Then Olympus stirs: Rumour tells King Jove of the harm "that a bucket was about to bring" (II, 28, vv. 3-4; translated here) [1]. Venus appears to Enzo, King of Sardinia, in a dream (III, 1-2), and Frederick II writes to him from Speyer (III, 7) [1]. But Frederick had been dead for almost a century [3]; the real Enzo, captured at Fossalta in 1249, died a prisoner in Bologna in 1272 [9][10]. The final peace leaves "the bucket" to Modena and "the king of the Sardinians" to Bologna (XII, 77) [1]. The poem's raid happens in spring, "la stagion novella" (I, 7); the real battle was in November. And neither Passerino Bonacolsi nor Zappolino is ever named in the text.

### The real battle

On 15 November 1325 [6][7], Modena's Ghibellines beat a much larger Guelph army from Bologna at Zappolino, in the hills west of Bologna (one Treccani entry says 25 November [8]). They were led by Passerino Bonacolsi, lord of Mantua [6]; Treccani gives the command to Rinaldo d'Este [7]. Passerino had been lord of Modena since 1312: the Modenese called him in "in the face of the danger of a Bolognese occupation" [8]. Visconti, Este and Mantuan contingents fought with him [7]. Wikipedia estimates 30,000 foot and 2,500 horse for Bologna against 5,000 foot and 2,800 horse for Modena [6].

The fight lasted about two hours and ended in a rout [6]. The victors ran palii under Bologna's walls to mock the city: four according to Wikipedia [6], three according to Treccani [7]. Then they went home with a wooden bucket, taken from a well outside Porta San Felice [6], "right inside the gate" [7] or in via San Felice [4]: the sources disagree. Treccani links it to Zappolino only "so it seems" [7]. In January 1326 the peace gave Bologna back its lost castles [6].

The original bucket is in Modena's Palazzo Comunale, in the Camerino dei Confirmati; a copy is shown in the Ghirlandina tower [4][5].

### The old frontier

After the Lombard invasion, Italy split into *Langobardia* and *Romania*, the lands left to the Byzantines: hence the name Romagna [13]. The Exarchate of Ravenna reached west to the Panaro [14]. Bologna answered to Ravenna [11]. Modena's land was a war zone between "the Greeks from Bologna and the Lombards from Reggio" [12]. According to the historian Igor Santos Salazar, King Rothari took Modena for good in 643, and the frontier stayed on the old Scoltenna, today's Panaro, until 727 [15].

In 727-728 Liutprand crossed it [14][28]. Paul the Deacon lists "the castra of Emilia, Feronianum and Montembellium, Buxeta and Persiceta", and then Bologna (VI, 49) [26]. The *Liber Pontificalis* says those castles "se tradiderunt", gave themselves up [15]. Liutprand also founded Cittanova, west of Modena [12]. In 752 the abbey of Nonantola was founded in the old border strip [27].

In 774 Charlemagne took the Lombard kingdom; Bologna was still Lombard [17]. The donations of Pepin and Charlemagne promised the Exarchate to the pope, but their text is "very doubtful" [13][18]. Bologna then lived under a "double subjection", to Ravenna and to Rome [11], and only in 1278 swore loyalty to the pope [17].

There were real differences. Lombard law was "personal", tied to the people [21]; the Exarchate was ruled "with Roman-Byzantine laws, language and customs" [20]; Bologna's law school grew from ties with Ravenna's [11]. But the Church did not divide them: from the 5th century the dioceses of Bologna and Modena both belonged to Ravenna [19]. The name stuck: Dante's Romagna lies "between the Po, the mountains, the sea and the Reno", and in his lament for the "Romagnuoli" he names Bologna (*Purg.* XIV, 92-100) [23].

### A reading, not a proof

Many read the rivalry as a child of that border. The State Archive of Modena says the old frontier strip along the Panaro "also influenced" today's provincial boundary [22]. As early as 969, Otto I settled a dispute over the boundary between the two cities' dioceses, a dispute "renewed in the following centuries" [12]. And Monteveglio, once a Byzantine stronghold between the Samoggia and the Panaro [16], is a few kilometres from Zappolino [6].

But a straight line from the 8th century to the 14th is an interpretation. Santos Salazar describes a "fluid" frontier that separated "two different loyalties", not two worlds [15]. After 774 Persiceto came under the Modenese county of Cittanova [16]. In 1168 Modena joined the Lombard League, as Bologna did, and the rivalry "quietened somewhat" [12][25]. From 1226 Modena sided with the Empire, a choice Treccani calls "fatal" precisely because of its quarrels with Bologna [12]: rivalry first, party label after. After Fossalta Modena turned Guelph, and in 1288 it gave itself to the Guelph Obizzo d'Este [12]. The Este, "Guelphs by ancient tradition", fought with the Ghibellines in 1325 [7]. Fulcieri da Calboli, Bologna's capitano del popolo in 1325, had been podestà of Modena in 1306 [24]. At Zappolino, Bolognese exiles fought for Modena and Modenese exiles for Bologna [6]. The border is real; the thousand-year feud is a story. A good one, but a reading.

### Sources

Numbered as in the Italian list above ([1]–[28]). Quotations from Italian and Latin sources are translated here; the originals are in the Italian section.

## Where the sources disagree

1. **Battle date.** 15 Nov 1325 (it.wiki, DBI Rinaldo d'Este, Comune di Modena) vs 25 Nov (DBI Bonacolsi). HISTORY.md already notes this, plus DBI Formaglini and Griffoni.
2. **Who commanded Modena's side.** Passerino (it.wiki "agli ordini di") vs Rinaldo d'Este "alla testa" (DBI Este).
3. **Palii.** Four (it.wiki) vs three (DBI Este). HISTORY.md also has one (DBI Azzone).
4. **Where the bucket was taken.**
   - Outside Porta San Felice (it.wiki).
   - "fin dentro la porta" (DBI Este).
   - A public well in via San Felice (Comune di Modena, salestoriche).
   - "sin entro le mura" (Comune di Modena, Ghirlandina page).
5. **Fossalta date.** 26 May 1249 (en.wiki citing Grillo 2023; it.wiki infobox) vs 25 May (it.wiki body).
6. **Enzo's birth.** c. 1218 (en.wiki) vs c. 1220 (it.wiki).
7. **1296 losses.** Bazzano and **Savignano**, with papal arbitration in **1298** (it.wiki Battaglia di Zappolino) vs Bazzano and **Savigno**, confirmed in **1296** (it.wiki Guerra della secchia rapita; en.wiki War of the Bucket). Savignano sul Panaro and Savigno are different places.
8. **When the Lombards held Modena.**
   - The Byzantines retook it in 590 (EI Modena; it.wiki Esarcato says the gains were lost again in the early 7th century).
   - "definitiva conquista … da parte di re Rotari nel 643" (Santos Salazar).
   - "Tra 500 e 700 … avamposto del regno longobardo" (it.wiki Storia di Modena, vague).
9. **The frontier line.**
   - Panaro (it.wiki Esarcato; EI Bologna: Lombards "a occidente del Panaro").
   - "antico corso del fiume Scoltenna (l'attuale Panaro)" (Santos Salazar).
   - A "larga fascia territoriale percorsa dall'antico Panaro" (ASMO).
   - A fortification belt "tra i corsi del Samoggia e del Panaro" (it.wiki Monteveglio).
   - The Roman/diocesan boundary of Modena was instead the **Samoggia** (EI Modena), and the Modenese county reached the Samoggia again after 774 (it.wiki San Giovanni in Persiceto).
   - So "the frontier" was a band between the Samoggia and the Panaro, not a line. Santos Salazar explicitly rejects a linear limes.
   - en.wiki Fossalta says the Panaro branch near Sant'Ambrogio was still called the Scoltenna in 1249.
10. **Liutprand's conquest.**
    - Year: 727 (it.wiki Storia di Bologna; en.wiki Liutprand; Santos Salazar) vs 727–728 (EI Bologna; it.wiki Esarcato) vs 728 (it.wiki Langobardia Maior).
    - The list of castra differs:
      - The *Liber Pontificalis* has Ferronianus, Montebelli, Verabulum, with Buxo and Persiceta.
      - Paul the Deacon has Feronianum, Montembellium, Buxeta, Persiceta, and Bononiam, without Verabulum.
      - it.wiki renders them as "Frignano, Monteveglio, Busseto, Persiceto", dropping Verabolo. Identifying Buxo/Buxeta with **Busseto** (near Parma) is it.wiki's and looks doubtful; no source found discusses it, so **unverified**. No identification of Verabulum was found in the sources read.
11. **Bologna after 774.**
    - "rimase longobarda fino al 774 … ufficialmente unita al regno d'Italia" (it.wiki Storia di Bologna).
    - "Bologna, con l'Esarcato, fu concessa al papa" plus "doppia soggezione" (EI Bologna).
    - Bologna is not among the cities Aistulf returned in 756 (it.wiki Promissio).
    - Bologna is listed in Otto I's 962 diploma (Santos Salazar).
    - Effective imperial lordship lasted until 1278 (EI Romagna).
12. **When papal sovereignty was settled.** Rudolf's renunciation in **1274** (EI Bologna) vs **1278** (EI Romagna) vs **1280** (Santos Salazar). Bologna's oath to Nicholas III was in **1278** (it.wiki Storia di Bologna).
13. **Bologna's church joins Ravenna's province.** 430 (it.wiki Storia di Bologna) vs "verso la fine del V secolo" (it.wiki Arcidiocesi di Bologna).
14. **Nonantola's founding.** 752 (it.wiki Abbazia) vs 753 (it.wiki Storia di Modena).
15. **Date given for the poem.** 1622 (DBI, EI, Comune di Modena salestoriche) vs "del 1630" (Comune di Modena Ghirlandina page, meaning the definitive edition).
16. **Modena's allegiance.**
    - en.wiki War of the Bucket says Modena was a "staunch" imperial city from 1176.
    - EI Modena: Modena was in the Lombard League (1168); imperial from 1226; Guelph after 1249 and fully so from 1264; under the Guelph Este from 1288; under Passerino (imperial vicar) from 1312; it surrendered to the Church in 1327.
    - en.wiki is an oversimplification.

## What is uncertain, and how the note handles it

- **The "line from the 8th century to 1325" is presented explicitly as a reading.**
  - The pro-continuity points are documented: ASMO on the provincial boundary; EI on the 969 diocesan dispute "rinnovato nei secoli successivi"; it.wiki's "antica questione dei confini"; Monteveglio a few km from Zappolino.
  - The counter-points are documented too: Santos Salazar's "labile" frontier and "due differenti lealtà"; Persiceto under Modena after 774; both cities in the Lombard League; Modena Guelph 1249–1306; the Este switching sides; exiles on both sides; Fulcieri da Calboli serving both cities.
  - "Rivalry first, party label after" is presented as EI Modena's reading ("fatale … dati i suoi contrasti con Bologna"), not as fact.
- **Roman vs Lombard law.** No source read says that 8th-century Bologna specifically used Roman law against Lombard-law Modena. The note says only what the sources say: Lombard law was personal; the Exarchate kept Roman-Byzantine laws and customs; Bologna's law school is related to Ravenna's (EI). Santos Salazar warns against overstating the difference.
- **Church ties.** The brief suggested "Bologna's church ties to Ravenna" as a difference. Per it.wiki, **Modena's diocese was also in Ravenna's province from the 5th century** (until 1582). The note says the Church did not divide the two cities.
- **Romagna and Bologna.** Today Romagna excludes Bologna (east of the Sillaro). The name comes from *Romania* = Byzantine Italy. In the 12th century Bologna counted as "Romania" in the Lombard League (EI) and as "alta Romagna" (EI). The note does not claim that Bologna is "in Romagna".
- **The 1325 well and gate.** As in HISTORY.md. The note gives the three versions.
- **When the original bucket moved from the Ghirlandina to the Palazzo Comunale.** Still not found, as HISTORY.md says.
- **Absence of Passerino and Zappolino from the poem.** Based on a text search of the 12 Wikisource canto pages (1930 edition). The cantos' "argomenti" were included in the search. The front matter (prefaces, Salviani's *Dichiarazioni*) was not searched.

## The map

The page's map (Reference.MapView) is a sketch: the places by their coordinates, the Panaro and
the Reno through towns on their banks (approximate; the lower courses of both have changed since
the Middle Ages, so only the middle courses are drawn), the frontier as a band along the Panaro,
not a line.

Sources for the points:
- Wikidata P625 via the it.wiki sitelinks: Bologna, Modena, Ravenna, Zappolino, San Giovanni in Persiceto, Castelfranco Emilia, Bazzano, Porta San Felice, Pavia, Abbazia di Nonantola.
- Wikipedia coordinates API: Monteveglio, Nonantola, Crespellano, Casalecchio, Spilamberto, Vignola, Reggio Emilia, Ferrara, Imola.
- OpenStreetMap Nominatim: Fossalta, Cittanova, Oliveto.
- River courses are an approximation through towns on their banks. **Treat every river point as approximate**, and note that the lower courses of both rivers have changed since the Middle Ages.

#### Cities and sites

| Place | Lat | Lon | Note |
|---|---|---|---|
| Bologna (centre) | 44.494 | 11.343 | Wikidata |
| Porta San Felice, Bologna | 44.499 | 11.327 | Wikidata |
| Modena (centre) | 44.646 | 10.926 | Wikidata |
| Ravenna | 44.416 | 12.202 | Wikidata |
| Zappolino | 44.436 | 11.111 | Wikidata |
| Monteveglio | 44.467 | 11.100 | it.wiki |
| Oliveto (Valsamoggia) | 44.473 | 11.124 | Nominatim |
| San Giovanni in Persiceto | 44.641 | 11.185 | Wikidata |
| Nonantola (abbey) | 44.678 | 11.044 | Wikidata |
| Cittanova (Modena) | 44.646 | 10.843 | Nominatim; Liutprand's Cittanova, about 7 km west of Modena per EI |
| Fossalta (Modena) | 44.626 | 10.976 | Nominatim (modern district on the Tiepido, east of Modena). The battle site is approximate. |
| Castelfranco Emilia | 44.597 | 11.053 | Wikidata |
| Bazzano | 44.503 | 11.086 | Wikidata |
| Crespellano | 44.511 | 11.131 | it.wiki |
| Casalecchio di Reno (Reno weir) | 44.483 | 11.283 | it.wiki |
| Reggio Emilia | 44.700 | 10.633 | it.wiki (Lombard side) |
| Ferrara | 44.839 | 11.618 | it.wiki |
| Imola | 44.353 | 11.715 | it.wiki |
| Pavia (Lombard capital) | 45.185 | 9.155 | Wikidata |

#### Panaro (approximate; flows south to north, east of Modena)

The upper river is called the Scoltenna above its confluence with the Leo (it.wiki Panaro). Points from south to north:

| Point | Lat | Lon | Note |
|---|---|---|---|
| Pievepelago (Scoltenna, upper valley) | 44.21 | 10.62 | |
| Fanano (Leo valley) | 44.21 | 10.80 | |
| Scoltenna–Leo confluence | ~44.30 | ~10.83 | **rough guess** |
| Marano sul Panaro | 44.457 | 10.972 | |
| Vignola | 44.481 | 11.002 | |
| Savignano sul Panaro | 44.483 | 11.033 | east bank |
| Spilamberto | 44.533 | 11.017 | |
| San Cesario sul Panaro | 44.561 | 11.034 | |
| Via Emilia crossing near Sant'Ambrogio | ~44.62 | ~11.00 | **approximate**; about 5 km east of Modena |
| Bomporto | 44.733 | 11.033 | |
| Camposanto | ~44.79 | ~11.14 | **approximate**; no coordinates retrieved |
| Finale Emilia | 44.832 | 11.296 | |
| Mouth into the Po near Bondeno | 44.926 | 11.426 | Wikidata point for "Panaro" |

#### Reno (approximate; flows from the Tuscan Apennines north past Bologna's west side, then east to the Adriatic)

| Point | Lat | Lon | Note |
|---|---|---|---|
| Pracchia (source area) | 44.056 | 10.908 | |
| Porretta Terme | 44.160 | 10.973 | |
| Sasso Marconi | 44.400 | 11.250 | |
| Casalecchio | 44.483 | 11.283 | weir; the canal to Bologna starts here |
| West of Bologna (Borgo Panigale area) | ~44.52 | ~11.30 | **approximate** |
| North of Bologna, near Poggio Renatico | ~44.76 | ~11.45 | **approximate** |
| Argenta | 44.615 | 11.837 | |
| Mouth at Casal Borsetti | 44.552 | 12.280 | |

Per it.wiki Romagna, the lower Reno today runs in the bed of the former Po di Primaro. Its medieval lower course was different (the date of the change is not in the sources read), so for a 1325 or 727 map draw only the upper and middle course, as far as Bologna, with confidence.

#### Samoggia (optional; the eastern edge of the old border band)

The Samoggia flows north past Bazzano (44.503, 11.086) toward the plain west of Bologna and joins the Reno roughly around (44.68, 11.30). **Low confidence**: its course was not taken from a source.

#### Old border band

For a schematic map, shade the strip between the Panaro and the Samoggia, from the hills (Monteveglio, Zappolino) north to the plain (Castelfranco, Nonantola, Persiceto). Then draw the Panaro as the 643–727 frontier line, and label it as a band, not a wall.
