import Foundation

/// 十二宮的靈數同時就是九型人格的型號：靈數 5 即第五型。
/// 
/// 內容為作者提供的定本（中文），英／西／義為翻譯。
/// 這個檔案由 tools/gen_enneagram.py 產生，不要直接改；
/// 要改內容請改 tools/enneagram_data.py 再重新產生。
public enum Enneagram {

    /// 一共九型。
    public static let count = 9

    /// 每型的段落數。
    public static let sectionCount = 7

    /// 靈數幾就是第幾型。
    public static func type(forLifeNumber n: Int) -> Int { Num.r9(n) }

    /// 「第五型」／「Type 5」
    public static func label(_ type: Int, lang: Lang) -> String {
        let n = Num.r9(type)
        switch lang {
        case .zh: return "第\(["一", "二", "三", "四", "五", "六", "七", "八", "九"][n - 1])型"
        case .en: return "Type \(n)"
        case .es, .it: return "Tipo \(n)"
        case .ja: return "タイプ\(n)"
        }
    }

    /// 型名，例如「格物致知者」。
    public static func name(_ type: Int, lang: Lang) -> String {
        lang == .ja ? namesJa[Num.r9(type) - 1] : pick(names, type, lang)
    }

    /// 一行的性格摘要。
    public static func tagline(_ type: Int, lang: Lang) -> String {
        lang == .ja ? taglinesJa[Num.r9(type) - 1] : pick(taglines, type, lang)
    }

    /// 開頭的整段介紹。
    public static func summary(_ type: Int, lang: Lang) -> String {
        lang == .ja ? summariesJa[Num.r9(type) - 1] : pick(summaries, type, lang)
    }

    /// 第 index 個段落的標題（0 起算）。
    public static func sectionTitle(_ index: Int, lang: Lang) -> String {
        lang == .ja ? sectionTitlesJa[index] : pick(sectionTitles, index + 1, lang)
    }

    /// 第 index 個段落的條目（0 起算）。
    public static func section(_ type: Int, _ index: Int, lang: Lang) -> [String] {
        let table: [[[String]]]
        switch lang {
        case .zh: table = secZh
        case .en: table = secEn
        case .es: table = secEs
        case .it: table = secIt
        case .ja: table = secJa
        }
        return table[Num.r9(type) - 1][index]
    }

    /// 該型的代表色。九個型號各有一色，彼此分得開。
    public static func rgb(_ type: Int) -> (red: Double, green: Double, blue: Double) {
        let hex = colors[Num.r9(type) - 1]
        return (Double((hex >> 16) & 0xFF) / 255.0,
                Double((hex >> 8) & 0xFF) / 255.0,
                Double(hex & 0xFF) / 255.0)
    }

    private static func pick(_ table: [[String]], _ oneBased: Int, _ lang: Lang) -> String {
        let row = table[oneBased - 1]
        switch lang {
        case .zh: return row[0]
        case .en: return row[1]
        case .es: return row[2]
        case .it: return row[3]
        case .ja: return row[0]
        }
    }

    private static let colors: [Int] = [
        0x5A7184, 0xC4607E, 0xC79A3E, 0x8A5FA8, 0x2E8B8B, 0x5566B8, 0xD97B3C, 0xB34A3C, 0x4E8C5A
    ]

    private static let names: [[String]] = [
        ["完美主義者", "The Perfectionist", "El Perfeccionista", "Il Perfezionista"],
        ["熱心助人者", "The Helper", "El Ayudador", "Il Donatore"],
        ["成就至上者", "The Achiever", "El Triunfador", "Il Realizzatore"],
        ["浪漫藝術者", "The Individualist", "El Individualista", "L'Individualista"],
        ["格物致知者", "The Investigator", "El Investigador", "L'Investigatore"],
        ["謹慎忠誠者", "The Loyalist", "El Leal", "Il Leale"],
        ["享樂主義者", "The Enthusiast", "El Entusiasta", "L'Entusiasta"],
        ["天生領導者", "The Challenger", "El Desafiador", "Lo Sfidante"],
        ["和平主義者", "The Peacemaker", "El Pacificador", "Il Pacificatore"],
    ]

    private static let taglines: [[String]] = [
        ["有原則、有毅力、自我控制", "Principled, persevering, self-controlled", "Con principios, perseverante, con autocontrol", "Di principio, perseverante, autocontrollato"],
        ["慷慨、感恩、善於處理人際關係", "Generous, grateful, gifted with people", "Generoso, agradecido, dotado para el trato", "Generoso, riconoscente, portato per le relazioni"],
        ["適應力強、有野心、注意力集中", "Adaptable, ambitious, focused", "Adaptable, ambicioso, concentrado", "Adattabile, ambizioso, concentrato"],
        ["愛反省、有藝術才能、表情豐富", "Reflective, artistic, expressive", "Reflexivo, artístico, expresivo", "Riflessivo, artistico, espressivo"],
        ["觀察敏銳、求知欲強、注重隱私", "Perceptive, curious, private", "Perspicaz, curioso, reservado", "Perspicace, curioso, riservato"],
        ["勤奮、可靠、有責任心", "Hard-working, dependable, responsible", "Trabajador, fiable, responsable", "Laborioso, affidabile, responsabile"],
        ["有才藝、樂觀、積極主動", "Versatile, optimistic, self-starting", "Polifacético, optimista, con iniciativa", "Versatile, ottimista, pieno d'iniziativa"],
        ["有力量、果斷、自信有權威", "Powerful, decisive, self-assured", "Poderoso, decidido, con autoridad", "Potente, deciso, autorevole"],
        ["融洽、隨和、可以信任", "Harmonious, easy-going, trustworthy", "Armonioso, acomodaticio, de fiar", "Armonioso, accomodante, affidabile"],
    ]

    private static let summaries: [[String]] = [
        ["理性、有條理的類型。力圖保持高的標準和品質，總是注重細節，希望提高生產力，也習慣激勵他人提升自己、變得更有效並且做正確的事。由於條理性很強，對自己及他人會變得過於批判。不喜歡浪費和粗心，這一點可能會使他們無論大小鉅細都去插手，而且沒完沒了，會做出令人喪氣的批評。在最佳狀態，他們能夠做出正確的判斷、明智的決定，成為道德的模範，非常負責任。", "The rational, orderly type. They strive to keep standards and quality high, always attend to detail, and want to raise productivity. They habitually push others to improve, to become more effective and to do the right thing. Because they are so orderly, they can turn overly critical of themselves and of others. They dislike waste and carelessness, which can lead them to meddle in everything large and small, endlessly, and to offer criticism that is discouraging. At their best they judge soundly, decide wisely, become models of integrity and carry responsibility very well.", "El tipo racional y ordenado. Se esfuerzan por mantener altos el nivel y la calidad, cuidan siempre el detalle y quieren aumentar la productividad. Suelen empujar a los demás a mejorar, a ser más eficaces y a hacer lo correcto. Por ser tan ordenados, pueden volverse demasiado críticos consigo mismos y con los demás. Detestan el desperdicio y el descuido, lo que puede llevarles a intervenir en todo, grande o pequeño, sin fin, y a hacer críticas desalentadoras. En su mejor momento juzgan con acierto, deciden con sabiduría, se convierten en modelos de integridad y asumen muy bien la responsabilidad.", "Il tipo razionale e ordinato. Si sforzano di mantenere alti lo standard e la qualità, curano sempre il dettaglio e vogliono aumentare la produttività. Tendono a spingere gli altri a migliorare, a essere più efficaci e a fare la cosa giusta. Proprio perché così ordinati, possono diventare troppo critici verso se stessi e verso gli altri. Detestano lo spreco e la sbadataggine, il che può portarli a intromettersi in tutto, nel grande e nel piccolo, senza fine, e a muovere critiche scoraggianti. Al meglio giudicano con rettitudine, decidono con saggezza, diventano modelli di integrità e si assumono molto bene le responsabilità."],
        ["有愛心，善於處理人際關係的類型。對別人的需要很敏感，總是試圖滿足他人的需要。他們讚賞他人的才能，能夠扮演密友和向導的角色，擅長與人的交際。但是，他們對別人的要求很難說「不」，由於希望能夠更好地幫助別人，自己變得很有壓力。他們不喜歡沒有人情味的工作環境，這一點可能導致他們變得偏心，在人際關係方面浪費時間。在最佳狀態時，他們會有同理心、慷慨，幫助團隊建立更緊密的關係。", "The loving type, gifted at handling relationships. They are sensitive to what others need and always try to meet it. They appreciate other people's talents, can play confidant and guide, and are skilled with people. But they find it very hard to say no to a request, and the wish to help better puts them under great strain. They dislike impersonal working environments, which can make them play favourites and lose time in relationships. At their best they are empathetic and generous, and help a team build closer bonds.", "El tipo afectuoso, dotado para las relaciones. Es sensible a lo que los demás necesitan y siempre intenta satisfacerlo. Aprecia el talento ajeno, sabe hacer de confidente y de guía, y se maneja bien con la gente. Pero le cuesta muchísimo decir que no, y el deseo de ayudar mejor le somete a mucha tensión. No le gustan los entornos de trabajo impersonales, lo que puede llevarle a tener favoritos y a perder tiempo en las relaciones. En su mejor momento es empático y generoso, y ayuda al equipo a estrechar lazos.", "Il tipo affettuoso, portato per le relazioni. È sensibile a ciò di cui gli altri hanno bisogno e cerca sempre di soddisfarlo. Apprezza il talento altrui, sa fare da confidente e da guida ed è abile con le persone. Ma fatica moltissimo a dire di no, e il desiderio di aiutare meglio lo mette sotto forte tensione. Non ama gli ambienti di lavoro impersonali, il che può portarlo a fare favoritismi e a perdere tempo nelle relazioni. Al meglio è empatico e generoso, e aiuta la squadra a stringere legami più saldi."],
        ["適應力強，有野心的類型。知道如何按照顧客的期望更有效率地完成工作。他們往往很有吸引力、迷人、精力充沛，對自己、團隊和企業都有很強的察覺力。他們喜歡被人注意，經常被成功與威望的地位所吸引。樂於競爭，對地位和個人進步的需求促使他們成為工作狂，這一點可能導致他們為了保持領先的地位而走捷徑。在最佳狀態時，他們變得很有才華、令人欽佩，經常被人們看作是鼓舞士氣的模範。", "The adaptable, ambitious type. They know how to get work done more efficiently and in line with what the client expects. They tend to be attractive, charming and full of energy, with sharp awareness of themselves, their team and the business. They like to be noticed and are often drawn to positions of success and prestige. They enjoy competition, and the need for status and personal advancement drives them to become workaholics — which can lead them to cut corners to stay ahead. At their best they become genuinely talented and admirable, and are often seen as the model that lifts everyone's morale.", "El tipo adaptable y ambicioso. Sabe cómo sacar el trabajo adelante con más eficacia y conforme a lo que el cliente espera. Suele ser atractivo, encantador y lleno de energía, con una aguda percepción de sí mismo, de su equipo y del negocio. Le gusta que le noten y a menudo le atraen los puestos de éxito y prestigio. Disfruta compitiendo, y la necesidad de estatus y de progreso personal le empuja a ser un adicto al trabajo, lo que puede llevarle a atajar para mantenerse delante. En su mejor momento resulta verdaderamente talentoso y admirable, y suele verse como el modelo que levanta la moral de todos.", "Il tipo adattabile e ambizioso. Sa come portare avanti il lavoro con più efficacia e in linea con ciò che il cliente si aspetta. Tende a essere attraente, affascinante e pieno di energia, con acuta consapevolezza di sé, della squadra e dell'azienda. Ama farsi notare ed è spesso attratto da posizioni di successo e prestigio. Gode della competizione, e il bisogno di status e di avanzamento personale lo spinge a diventare stacanovista, il che può portarlo a tagliare le curve per restare avanti. Al meglio diventa davvero talentuoso e ammirevole, e viene spesso visto come il modello che risolleva il morale di tutti."],
        ["愛反省，有藝術才能的類型。表情豐富，能給人深刻的印象，自我吸引，情緒變化無常。自我型散發出獨特的魅力。在他們對好的詞語、創意及個人對產品的影響標準的追求上，他們不會妥協。他們不喜歡沒有創造力的工作。對批評過度敏感，這一點可能會導致他們變得情緒無常，工作沒有規律。在最佳狀態時，他們能將直覺力和創造力帶到工作中來，並用他們有深度和獨特的感覺改善工作，他們會欣賞其他的各種型格。", "The reflective, artistically gifted type. Expressive, able to leave a deep impression, self-absorbed, with moods that shift without warning. The Individualist gives off a singular charm. On the standard they hold for good language, for originality and for their own mark on the work, they will not compromise. They dislike work with no creativity in it. They are over-sensitive to criticism, which can leave them moody and irregular in their work. At their best they bring intuition and creativity to what they do, improve it with a depth and a singularity of feeling that is theirs alone, and come to appreciate every other type.", "El tipo reflexivo y con talento artístico. Expresivo, capaz de dejar honda impresión, ensimismado, de ánimo que cambia sin aviso. El Individualista desprende un encanto singular. En su exigencia sobre la buena palabra, la originalidad y la huella personal en el trabajo no transige. No le gusta el trabajo sin creatividad. Es hipersensible a la crítica, lo que puede dejarle voluble e irregular en el trabajo. En su mejor momento lleva intuición y creatividad a lo que hace, lo mejora con una hondura y una singularidad de sentimiento que solo él tiene, y llega a apreciar a todos los demás tipos.", "Il tipo riflessivo e dotato artisticamente. Espressivo, capace di lasciare un'impressione profonda, ripiegato su di sé, con umori che cambiano senza preavviso. L'Individualista emana un fascino singolare. Sullo standard che tiene per la parola giusta, l'originalità e la propria impronta nel lavoro non scende a compromessi. Non ama il lavoro privo di creatività. È ipersensibile alla critica, il che può renderlo lunatico e irregolare nel lavoro. Al meglio porta intuizione e creatività in ciò che fa, lo migliora con una profondità e una singolarità di sentimento che sono solo sue, e arriva ad apprezzare ogni altro tipo."],
        ["觀察敏銳，好爭論的類型。求知欲強，創新，注重隱私，古怪。思考型是精力充沛的學習者和實驗家，特別是在專業技術領域。他們喜歡跟從他們的好奇心去理解細節，探索原理。他們有很強的分析能力，鍾情於探索發現，而不是計劃時間去約束和建立關係。他們不健康時可能會變得傲慢，不同他人做溝通，並經常會有思想上的鬥爭。在最佳狀態時，思考型變得有遠見，能夠將全新的理念帶到工作中。", "The keenly observant, argumentative type. Hungry to know, inventive, protective of privacy, eccentric. The Investigator is an energetic learner and experimenter, especially in technical fields. They like to follow their curiosity into the detail and explore the principle behind things. Their analytical power is strong, and they love discovery rather than scheduling time to commit to and build relationships. Unhealthy, they can turn arrogant, stop communicating with others and struggle constantly inside their own head. At their best the Investigator becomes far-sighted, able to bring wholly new ideas into the work.", "El tipo de aguda observación y gusto por discutir. Ávido de saber, innovador, celoso de su intimidad, excéntrico. El Investigador es un aprendiz y experimentador incansable, sobre todo en campos técnicos. Le gusta seguir su curiosidad hasta el detalle y explorar el principio de las cosas. Su capacidad de análisis es fuerte y ama descubrir, más que reservar tiempo para comprometerse y construir relaciones. Insano, puede volverse arrogante, dejar de comunicarse y librar luchas constantes dentro de su cabeza. En su mejor momento se vuelve clarividente, capaz de traer ideas del todo nuevas al trabajo.", "Il tipo dall'osservazione acuta e amante della discussione. Avido di sapere, innovativo, geloso della propria intimità, eccentrico. L'Investigatore è uno studioso e sperimentatore instancabile, soprattutto in campi tecnici. Ama seguire la curiosità fin nel dettaglio ed esplorare il principio delle cose. La sua capacità di analisi è forte e ama scoprire, più che riservare tempo per impegnarsi e costruire relazioni. Malsano, può farsi arrogante, smettere di comunicare e combattere continue lotte dentro la propria testa. Al meglio diventa lungimirante, capace di portare nel lavoro idee del tutto nuove."],
        ["吸引注意力，忠誠的類型。討人喜歡，有責任心，焦慮，充滿懷疑。忠誠型勤奮、可靠，他們能夠建立工作聯盟以使工作更加有效地完成。他們能夠評定他人的動機和優點，從工作環境中尋找潛在的問題。他們不喜歡面對危機，希望大家意見一致，並對未來有預見。如果沒有團隊賦予的權利，他們會變得遲疑不決，在採取行動方面就有很大的困難，變得總是指責他人。在最佳狀態時，忠誠型很有信心、獨立、有勇氣，往往可以將團隊帶回到他的根本價值上。", "The attention-drawing, loyal type. Likeable, responsible, anxious, full of doubt. The Loyalist is hard-working and dependable, and can build the alliances at work that get things done more effectively. They can weigh other people's motives and merits, and look for the problems latent in a working environment. They dislike facing a crisis, want everyone to agree, and want to see the future coming. Without authority granted by the group they grow hesitant, find action very difficult and fall into blaming others. At their best the Loyalist is confident, independent and brave, and can often bring a team back to its founding values.", "El tipo que atrae la atención y es leal. Agradable, responsable, ansioso, lleno de dudas. El Leal es trabajador y fiable, y sabe construir en el trabajo las alianzas que hacen que las cosas salgan mejor. Sabe medir los motivos y los méritos ajenos y busca los problemas latentes del entorno laboral. No le gusta afrontar una crisis, quiere que todos coincidan y quiere ver venir el futuro. Sin la autoridad que le da el grupo se vuelve indeciso, le cuesta muchísimo actuar y cae en culpar a los demás. En su mejor momento es seguro, independiente y valiente, y a menudo puede devolver al equipo a sus valores fundacionales.", "Il tipo che attira l'attenzione ed è leale. Simpatico, responsabile, ansioso, pieno di dubbi. Il Leale è laborioso e affidabile, e sa costruire sul lavoro le alleanze che fanno riuscire meglio le cose. Sa valutare i moventi e i meriti altrui e cerca i problemi latenti nell'ambiente di lavoro. Non ama affrontare una crisi, vuole che tutti concordino e vuole vedere arrivare il futuro. Senza l'autorità conferita dal gruppo diventa esitante, fatica moltissimo ad agire e cade nell'incolpare gli altri. Al meglio è sicuro, indipendente e coraggioso, e spesso sa riportare la squadra ai suoi valori fondanti."],
        ["有才藝，樂觀的類型。積極主動，才藝廣泛，衝動，精力分散。享樂型在變化、多樣性、刺激和創新方面非常擅長。他們表達清楚，有幽默感，能夠讓其他人支持他們的想法。享樂型總是追趕潮流，尋求新的可能性和觀點。他們能夠同時進行多個工作，但不能堅持。不健康時他們會變得很嘮叨，注意力分散，能量不集中，許多工作都會半途而廢。在最佳狀態時，享樂型會將焦點集中在有價值的目標上，工作會非常有效率。", "The versatile, optimistic type. Self-starting, broadly talented, impulsive, with energy spread thin. The Enthusiast excels at change, variety, stimulation and innovation. They express themselves clearly, have a sense of humour, and can win other people over to their ideas. The Enthusiast always chases the trend, looking for new possibilities and new angles. They can run several jobs at once, but cannot keep at them. Unhealthy, they become talkative, scattered in attention and unfocused in energy, leaving much of their work half done. At their best the Enthusiast fixes their focus on a goal worth having and works with real efficiency.", "El tipo polifacético y optimista. Con iniciativa, de talento amplio, impulsivo, con la energía repartida. El Entusiasta destaca en el cambio, la variedad, el estímulo y la innovación. Se expresa con claridad, tiene humor y sabe ganar a otros para sus ideas. Siempre persigue la moda, buscando nuevas posibilidades y nuevos enfoques. Puede llevar varios trabajos a la vez, pero no sostenerlos. Insano, se vuelve hablador, disperso en la atención y desenfocado en la energía, y deja mucho a medias. En su mejor momento fija su foco en una meta que valga la pena y trabaja con verdadera eficacia.", "Il tipo versatile e ottimista. Pieno d'iniziativa, di talento ampio, impulsivo, con l'energia sparsa. L'Entusiasta eccelle nel cambiamento, nella varietà, nello stimolo e nell'innovazione. Si esprime con chiarezza, ha umorismo e sa conquistare gli altri alle proprie idee. Insegue sempre la tendenza, cercando nuove possibilità e nuovi punti di vista. Può portare avanti più lavori insieme, ma non sostenerli. Malsano, diventa loquace, disperso nell'attenzione e non focalizzato nell'energia, e lascia molto a metà. Al meglio fissa il proprio fuoco su un obiettivo che vale e lavora con vera efficacia."],
        ["有力量，果斷的類型。自信，有權威，倔強，對抗。權威型很清楚他們想要做什麼，並總是有能力把它做好。他們能夠做困難的決定，並把嚴重的問題看作是對他們的挑戰，克服當中的困難。他們希望佔據支配的地位，覺得委託任務或與他人分享領導的地位是非常困難的。他們樂於支持、保護並激勵他人，但在不健康時他們會威脅他人按照他們的方式行事，在企業內部和外部樹立不必要的敵人。在最佳狀態時，權威型變得寬宏大量，用他們的力量去提高其他人的生活水準。", "The powerful, decisive type. Self-assured, authoritative, headstrong, confrontational. The Challenger knows exactly what they want to do and always has the capacity to do it well. They can make hard decisions, treat serious problems as a challenge to them, and overcome the difficulty in them. They want the commanding position, and find delegating a task or sharing leadership very hard. They are glad to support, protect and inspire others, but unhealthy they will threaten people into doing things their way, making unnecessary enemies inside the business and outside it. At their best the Challenger becomes magnanimous, using their strength to raise the standard of other people's lives.", "El tipo poderoso y decidido. Seguro de sí, con autoridad, obstinado, confrontador. El Desafiador sabe exactamente qué quiere hacer y siempre tiene la capacidad de hacerlo bien. Toma decisiones difíciles, ve los problemas graves como un desafío y supera la dificultad que encierran. Quiere el puesto de mando y le cuesta mucho delegar una tarea o compartir el liderazgo. Le gusta apoyar, proteger e inspirar a otros, pero insano amenazará a la gente para que haga las cosas a su manera, creando enemigos innecesarios dentro y fuera de la empresa. En su mejor momento se vuelve magnánimo y usa su fuerza para elevar el nivel de vida de los demás.", "Il tipo potente e deciso. Sicuro di sé, autorevole, ostinato, incline allo scontro. Lo Sfidante sa esattamente cosa vuole fare e ha sempre la capacità di farlo bene. Prende decisioni difficili, considera i problemi gravi come una sfida e supera la difficoltà che contengono. Vuole la posizione di comando e trova molto difficile delegare un compito o condividere la leadership. È contento di sostenere, proteggere e ispirare gli altri, ma malsano minaccerà le persone perché facciano a modo suo, creandosi nemici inutili dentro e fuori l'azienda. Al meglio diventa magnanimo e usa la propria forza per innalzare il tenore di vita degli altri."],
        ["融洽、隨和的類型。接受能力強，可以信任，自滿。和諧型通過強調團隊中的正面事物創造協調的團隊，這樣就能夠緩和衝突和緊張的狀態。他們支援、包容他人，能與他人共同工作，謙卑。他們不喜歡團隊中的衝突，總是試圖建立和諧、穩定的關係。但他們可能會因為要附和他人而避免堅持自己的觀點，從而內心非常生氣。不健康時，他們的工作會變得沒有效率、固執、疏忽。在最佳狀態時，他們能夠協調差異，將人們聚集在一起創造一個穩定但有活力的環境。", "The harmonious, easy-going type. Highly accepting, trustworthy, complacent. The Peacemaker creates a harmonious team by emphasising what is positive in it, and so eases conflict and tension. They support and accommodate others, work well alongside people, and are humble. They dislike conflict in a team and always try to build harmonious, stable relations. But in going along with others they may avoid holding to their own view, and grow very angry inside. Unhealthy, their work becomes inefficient, stubborn and neglectful. At their best they can reconcile differences and draw people together into an environment that is stable and yet alive.", "El tipo armonioso y acomodaticio. Muy receptivo, de fiar, complaciente. El Pacificador crea un equipo armónico subrayando lo positivo que hay en él, y así alivia el conflicto y la tensión. Apoya y acoge a los demás, trabaja bien junto a la gente y es humilde. No le gusta el conflicto en el equipo y siempre intenta construir relaciones armónicas y estables. Pero, por seguir la corriente, puede evitar sostener su propia opinión y enfadarse mucho por dentro. Insano, su trabajo se vuelve ineficaz, terco y descuidado. En su mejor momento sabe conciliar diferencias y reunir a la gente en un entorno estable y a la vez vivo.", "Il tipo armonioso e accomodante. Molto ricettivo, affidabile, compiacente. Il Pacificatore crea una squadra armoniosa sottolineando ciò che di positivo vi è, e così allevia il conflitto e la tensione. Sostiene e accoglie gli altri, lavora bene accanto alle persone ed è umile. Non ama il conflitto nella squadra e cerca sempre di costruire relazioni armoniose e stabili. Ma, per assecondare gli altri, può evitare di sostenere la propria opinione e arrabbiarsi molto dentro. Malsano, il suo lavoro diventa inefficace, testardo e trascurato. Al meglio sa conciliare le differenze e riunire le persone in un ambiente stabile e insieme vivo."],
    ]

    private static let sectionTitles: [[String]] = [
        ["形成性格的背景", "How the character forms", "Cómo se forma el carácter", "Come si forma il carattere"],
        ["外在表現", "How it shows on the outside", "Cómo se manifiesta por fuera", "Come si manifesta all'esterno"],
        ["處於安定和人格提升時", "When secure and growing", "En seguridad y crecimiento", "In sicurezza e crescita"],
        ["處於壓力和自我防衛時", "Under stress and on the defensive", "Bajo estrés y a la defensiva", "Sotto stress e sulla difensiva"],
        ["健康的特點", "Healthy traits", "Rasgos sanos", "Tratti sani"],
        ["一般的特點", "Average traits", "Rasgos promedio", "Tratti nella media"],
        ["不健康的特點", "Unhealthy traits", "Rasgos insanos", "Tratti malsani"],
    ]

    private static let secZh1: [[String]] = [
        [
            "小時候便察覺到，他們並不被看成是完美的，注意力都聚集在讓自己變成值得被愛的人。", "感覺自己一直處在批判的眼光下，從未被肯定做對了任何事，反而是被要求做得更好。",
            "可能擁有會公然生氣或批判的父母，口頭上只有責備、不贊成而沒有愛。", "有些人的狀況是，他們是家中的長子或長女，被期望為其他弟妹背負起責任並承擔責難。"
        ],
        [
            "自我要求嚴格，顯現出急躁、緊張、愛批評、控制、自以為是，以及難以克制地追求完美，而且傾向控制身邊的一切。",
            "壓抑情緒，認為情緒起伏會讓他們犯錯。做事獨立，原則性強而且有高度責任感，以工作填滿所有時間。", "只接受正確的事情，對於那些他們認為不符合正確標準的需要置之不理。",
            "認為他們的標準就是規則，並相信「人人都知道」這些規則，他們痛恨那些打破規則而且成功逃脫的人。"
        ],
        [
            "走向第七型，會放下拘謹的形象，能夠自嘲，有創意，肯作新嘗試，會接納他人意見。", "在放鬆自在時，一號又有點七號的特性，變得輕鬆、隨意，甚至可將一切規矩拋諸腦後。"
        ],
        [
            "走向第四型，情緒化，反覆無常，憂鬱，自我批判，有時會自戀自憐，自暴自棄，沮喪和充滿無用感，但卻會執著和堅持到底。",
            "在受壓力時，一號有少許四號的元素，變得非常自我，強調個人感受。這是由於他們覺得自己得不到別人的理解，或看見太多不公平的事。",
            "再加上一號自我要求高，有時也會因為達不到自己的要求而變得憂鬱、沮喪。而這種抑壓可以盤纏心中許多年，所以很多一號誤以為自己是四號。"
        ],
        [
            "容忍、講理、客觀。", "是非分明，理想崇高，願意為社會進步而改革。", "自律性高，決定當天要做的事，絕不會拖到第二天。", "判斷力高。", "道德標準極高。"
        ],
        [
            "理想主義、嚴格的邏輯性、完美主義者。", "害怕犯錯。", "愛批評別人。", "常想嚴格控制或改變別人。", "做事非黑即白，沒有中間地帶。"
        ],
        [
            "不寬容、妄想、懲罰性。", "自以為是，總以為自己對，別人錯。", "愛在雞蛋裡挑骨頭。", "偽君子，滿口仁義道德，背地裡卻做不見得光的事。", "心胸狹窄。"
        ],
    ]

    private static let secZh2: [[String]] = [
        [
            "絕大多數的博愛型在童年時代是通過滿足他人的願望來獲得愛和安全感，所以從小就相信，要想生存下去，就必須獲得他人的認可。",
            "他們會把人際關係視作維持生存的最重要條件，所以會盡力爭取他人的支持及認同，避免他人的反對。",
            "亦會經常不自覺地改變自己、迎合他人；他們知道該如何表現，才能獲得歡迎，從而獲得他人的關愛。"
        ],
        [
            "爭取他人的支持，避免他人的反對；努力改變自己，迎合他人。", "認為自己很重要，亦會對自己的重要性及滿足他人的需要感到驕傲。",
            "在團體中喜歡與強勢人物交往，希望得到強權的保護，藉此在團體中擁有穩定的地位。",
            "對自己為了滿足他人而扮演的多個角色感到困惑：「我的每個朋友對我的看法都不同」「哪一個才是真正的我？」",
            "對「成功的男人」或「出色的女人」十分依戀。但相處久了，便會變回真正的自己——溫和友善、隨和，婉轉含蓄，喜歡幫助別人。"
        ],
        [
            "走向第四型，為自己的心願堅持到底。"
        ],
        [
            "走向第八型，橫蠻無理、自大、任性，將自己的主意強加於他人身上。"
        ],
        [
            "公正無私、情感的投入、寬大。", "能體恤別人，替人設想，同情別人處境。", "對人熱情，容易親近，是個受大眾歡迎的人。", "如德蘭修女般熱心助人。"
        ],
        [
            "諂媚、佔有、自我犧牲。", "渴望被人需要，常常過分熱心。", "佔有欲強，很想完全擁有對方。", "嫉妒心重，伴侶望著異性也不高興。",
            "覺得自己不可缺少，渴望回報；當付出後，渴望別人回報。"
        ],
        [
            "操縱、強制、感覺被犧牲。", "抱怨連連，常因為自己所做的事得不到別人認同而埋怨、批評；橫蠻無理、自大、任性，將自己主意強加於他人身上。"
        ],
    ]

    private static let secZh3: [[String]] = [
        [
            "從小就認為只有勝利者才值得擁有他人的愛，所以從小就忘記了自己的情感，一心要用出色的表現來獲得他們需要的愛。", "他們努力工作的目的就是為了獲得認可，成為佼佼者，在競爭中獲勝。"
        ],
        [
            "自信、野心勃勃、行動敏捷和熱心十足。表現出色，總是靠自己的能力得到一切。", "能把任何階層的形象都扮演得活靈活現；工作上亦往往表現出成功者的姿態。",
            "願意接受競爭，渴望勝利，而且十分注重他人眼裡反映出的自身形象。即使工作如何枯燥乏味，有成就的工作便是他們最喜歡的活動。他們不會理會自己的真實感受，所以感覺空虛。",
            "堅信個人價值在於所做的事，而不是個人本身，認為他人欣賞的是他們的工作成績，而不是他們本身。擁有樂觀性格，失敗絕不會影響他們。"
        ],
        [
            "走向第六型，會把自己奉獻給別人，並且因為這種行為而肯定自己更有價值。",
            "會是位成功的團隊領袖，有涵養，有實力，魅力非凡，並且忠誠，會適當地運用策略，不會操之過急，是不可多得的管理專才和團隊領導者。"
        ],
        [
            "走向第九型，從敵對的情感中分離出來，結果他們感覺自己什麼也不是，他們「一片空白」，人格解體，心中的空虛暴露無遺。"
        ],
        [
            "內在導向、適應力、企圖心。", "有自信心。", "精力充沛，能量高。", "精明。", "吸引力強，有神采。", "成就出眾。", "有同理心，能與人建立好關係。",
            "是個成功的領袖。"
        ],
        [
            "競爭、形象投射、表現輕蔑。", "好勝心強，常常想超越別人。", "著重包裝，唯因花太多時間包裝，忽略內涵細節。", "自命不凡，愛吹噓自己，說得天花亂墜。",
            "工於心計，因為三號為了勝利可以不惜一切，放下自尊，成就自己。"
        ],
        [
            "機會主義、口是心非、報復。", "愛利用別人，常覺得別人只是工具，不介意讓人踩肩膀，亦愛踩人肩膀。", "認為人與人之間只有利用，妒忌心重，常想贏別人。",
            "會用盡不同方法手段保護自己形象；他的手下做好事，他會邀功，甚至炒了下屬。若三號不健康，很容易會背叛他人，他只要成就，道德感情都放在一邊。"
        ],
    ]

    private static let secZh4: [[String]] = [
        [
            "普遍有被遺棄的經歷，總是帶著憂鬱感，核心問題是缺失感和時常降低的自尊。",
            "在成長經歷中，總是有被拋棄或者類似的經歷，或是父母離異，長期失去父愛或母愛；或是父母其中一方在他們生活中時而出現時而消失，他們因此而感到悲傷。",
            "在成年後，這種遺缺感也不會消失。他們因此若有所失，總是帶著憂鬱感。"
        ],
        [
            "情緒總是處在兩極狀態：極度的抑鬱或極度的亢奮，因為他們傾向誇張自己的情緒，忽視真實的感覺；而且很敏感，情緒容易波動。",
            "經常認為自己受傷害，表現無助，卻拒絕接受他人幫助。對已經擁有的，只看到缺點；對那些遙不可及的，卻能看到優點。這種變化加強了被拋棄的感覺和缺失的感覺。",
            "當別人有危難或受苦時，會拋開自己的麻煩，全力支持。", "當遇到困境時，可能會情緒低落，甚至做出錯誤行為。"
        ],
        [
            "走向第一型，會變得冷靜而較為理性，做事有原則及客觀，而不會再受控於變化無常的情緒。"
        ],
        [
            "走向第二型，會在感情道路上一意孤行，痴纏，任性，佔有欲強，會失落、抑鬱和行為反覆無常。"
        ],
        [
            "自覺、個性強、敏感性、同情心。", "創造力高，幻想力豐富。", "對別人的感受很靈敏。", "情感真摯，忠於自己的感受。", "表現自我。"
        ],
        [
            "幻想、自覺過度、脫離。", "容易質疑自己。", "感情脆弱。",
            "由於四號過分自我的性格，許多時候自小已不獲身邊的人認同，常被人批評任性、無紀律等。因慣於遭人否定，自我價值不高，會不信任自己，同時又覺得別人並不了解自己；這種累積的怨憤一旦爆發出來，便不可收拾。",
            "因此四號常有情緒化的表現。四號小孩很容易哭，自覺不好時會躲在一角，想透過這種抽離吸引成人注意。若自小有習慣製造脆弱，長大後亦會自憐、放縱。"
        ],
        [
            "自我抑制、自我折磨。", "嚴重沮喪，心情極差。", "自責，自卑，埋怨自己沒有用，憎恨自己至絕望地步，自覺已無生存價值。"
        ],
    ]

    private static let secZh5: [[String]] = [
        [
            "思考型的內心就如同座守衛森嚴的城堡，城堡的主人很少離開，總是躲在城堡的高牆後去觀看外面的人。", "他們覺得自己容易受到侵犯，城堡的牆上出現了裂縫，他們的秘密被偷走了。",
            "他們的防禦策略是撤退，盡量減少接觸及盡量保護自己的私人空間。"
        ],
        [
            "極需私密，內向而自給自足，盡量保持不被涉及的狀態；感到被威脅時，第一道防線是撤退。", "不表露情感，過度強調自我控制，在他人面前控制感覺，等到自己一個人的時候，才表露情感。",
            "喜歡觀察，冷靜思考，但沉默內向。", "希望能夠預測將要發生的事情。", "博學多聞，有學問、條理分明、表達含蓄。"
        ],
        [
            "走向第八型，有大將之風，勇於冒險，能將構思付諸實踐，樂意爭取達成自己的目標，勇謀兼備，會接受和關心別人，是一位不可多得的將相之材。"
        ],
        [
            "走向第七型，會變得不切實際，孤芳自賞，言過其實，常發白日夢而且有點神經質，經常理論多於一切，舉棋不定，不肯作出承諾，口若懸河地扮專家。"
        ],
        [
            "觀察力強。", "分析力強。", "好奇心強。", "聰明機敏，是科學家、學者、博士人才。"
        ],
        [
            "感情抽離。", "十問九不應。", "事事做旁觀者，做分析，沒法投入。", "愛冷嘲熱諷。", "事事只跟從自己想法，很少顧及別人感受。",
            "抗拒情感投入，一般談話沒問題，但一旦涉及感情，便會避開。"
        ],
        [
            "逃避，脫離人群，像歸隱深山般不見人。", "充滿敵意，憎恨世界，甚至覺得整個人類都邪惡麻煩。", "與現實脫節，不知許多事情為何會發生。", "精神極度緊張。"
        ],
    ]

    private static let secZh6: [[String]] = [
        [
            "幼時無法保護自己，導致疑心很重，經常懷疑他人的動機，尤其是權威人士的動機。", "往往失去了對權威的信任，絕大多數的忠誠型常說他們是被那些不值得信任的權威養大的。",
            "通常有一個普遍的成長背景：一個感覺無法保護自己的孩子，找不到安全的藏身之地。父母對孩子的懲罰或羞辱是導致這種信任缺失的主要原因，尤其是如果父母對待孩子的態度反覆無常的話。也有忠誠型說，他們的家庭中藏著不可告人的秘密，大家必須保持沉默。",
            "幼小的忠誠型必須學會預測父母的態度，因為這些成年人很有可能在沒有明顯徵兆的情況下突然對孩子大發雷霆。"
        ],
        [
            "對權威抱極端態度：要麼順從，要麼反抗。", "在團隊中，成為團體成員的機會多於成為領袖，並經常為那些被踐踏和受到不公平對待的人們代言。",
            "為別人做事盡心盡力，安於現狀，不喜歡轉換新環境。", "在壓力面前會表現得異常出色，在理想的條件下反而失去鬥志。"
        ],
        [
            "走向第九型，能順其自然，信任身邊的人，樂意效忠所屬的群體，並願意放下自己拘謹的態度和防衛機制，比以往更平和、有安全感、寬大，而且更放鬆。"
        ],
        [
            "走向第三型，變成工作狂，反應過敏，會輕率魯莽地做事，為求達到目的會不顧一切，並傷害那些曾傷害過他們的人。"
        ],
        [
            "自我肯定。", "親切可愛。", "抱著人人平等的觀念，不會欺壓別人。", "相信自己，也相信別人。", "積極行動。", "忠誠行動、值得信賴。"
        ],
        [
            "順從、逃避。", "害怕做決定。", "依附權威。", "優柔寡斷。", "頑強，反叛，表面附和，暗裡卻會批評別人的不是。"
        ],
        [
            "極度欠缺安全感。", "自卑心重。", "愛誇大問題。", "極度焦慮不安。", "受虐狂。"
        ],
    ]

    private static let secZh7: [[String]] = [
        [
            "享樂型的童年充滿了美好回憶，他們的回憶就像一本裝滿快樂照片的相冊；通常，他們的回憶中沒有痛苦。",
            "即使他們身邊發生了如父母離異等糟糕的事情，也很少會讓享樂型產生憎恨或者抱怨的情緒。"
        ],
        [
            "即使身邊發生糟糕的事情，他們都不會產生負面情緒，因他們的注意力總是自覺地向積極的回憶靠攏。",
            "總是能量充沛，只要感興趣，他們就願意努力工作；喜歡同時有很多選擇，後果可能是他們無法完全投入到某件事情中。", "很難對單一事件作出長久的承諾。",
            "喜歡新鮮感，追上潮流，不喜歡承受壓力，怕負面情緒。"
        ],
        [
            "走向第五型，懂得自我克制，心思縝密，會經過觀察和周詳的考慮才去做決定。會將自己深刻的體驗貢獻到環境上，不再害怕自己的快樂會被剝削。",
            "沒有特別需要時、舒服自在時，會有五號的性格，寧願避開人群，安靜下來，在家中舒服地看書，或去看海，什麼也不幹。"
        ],
        [
            "走向第一型，變得專制、容易發怒、固執而對人有所要求。如果某些人或事讓他們覺得似乎可以協助解決自己的不快樂，他們就會緊緊地捉著不放。",
            "七號受壓力時，會馬上啟動所有防衛系統，有著一號認真、挑剔的精神，只欠少了少許嚴謹。與一號不同的是，一號辦事認真是為了做得更好、做得正確，七號是為了去玩。"
        ],
        [
            "多才多藝。", "轉數高。", "容易學會新事物。", "容易解決問題。", "外向、達觀、感激。", "自發性強。", "充滿動力、熱心。", "精力充沛，能量高企。"
        ],
        [
            "沉迷慾望。", "愛玩、無節制。", "吃喝玩樂。", "一心多用。", "膚淺，給人一種只懂一點點卻裝作很懂的感覺。", "過度活躍。"
        ],
        [
            "會攻擊，辱罵別人。", "極端失控。", "貪圖享受與排場。", "做任何事都要做到極致，不留餘地，愛出風頭，炫耀自己。", "行事衝動，誇張，不切實際。"
        ],
    ]

    private static let secZh8: [[String]] = [
        [
            "童年時他們自小被灌輸的思想就是強者受到尊敬，弱者遭到拒絕，他們要依靠自己強硬的外表才得以生存。",
            "儘管如此，他們的世界總是被那些比他們更高大、更強壯的人所主宰，而這些人企圖控制他們的生活。", "為了保護自己，他們會爭取成為強者或領導者，希望能夠用自己的能力來控制局勢。"
        ],
        [
            "以強者或領導者的姿態出現，希望控制其他強勁的競爭者，願意採取任何形式的對抗把對手擊敗。", "設定嚴格要求控制那些可能影響自己生活的人；但自己往往會以行為打破那些嚴格要求。",
            "喜歡保護別人，但往往會出現幫倒忙的情況。", "當受到羞辱或傷害時會產生複仇思想。", "追求權力，講求實力，有正義感，喜歡做「大哥」。"
        ],
        [
            "走向第二型，俠骨柔腸，慷慨而樂於助人，有理想抱負，能濟世為懷，肯真誠和體貼地去關心別人，以笑容和愛心去緩和暴躁和衝動的心態。"
        ],
        [
            "走向第五型，固執倔強，遠離人群，會對人盤算，以自己的理據去迫人就範，有時扮專家。",
            "會開始妄想，認為他們的敵人可能會合在一起對抗他們，覺得自己不安全，於是從天不怕地不怕變成害怕每一個人。"
        ],
        [
            "自信心強。", "行動為主。", "天生領導者。", "勇敢寬宏。"
        ],
        [
            "只會保護自己。", "主觀，個人主義，不接受意見。", "愛控制別人，控制環境。", "自視過高。", "害怕受傷害，常常裝成有權勢、有力量的人。",
            "遇到壓力時不懂得面對，只懂得推開。"
        ],
        [
            "暴力：如暴君一樣。", "無情。", "獨裁。", "過度誇張。", "有毀滅性。"
        ],
    ]

    private static let secZh9: [[String]] = [
        [
            "和諧型覺得自己在小時候被忽視，並因此養成忽略自己真實需要的習慣。",
            "童年生活的一個共同點就是：沒有人聽取他們的意見，而且他們發現即使是直接表示憤怒，也不會有人重視他們的想法。",
            "當他們認識到自己的特權得不到重視，他們只能麻醉自己，分散自己的精力，讓大腦把自己忘記，所以經常無法了解自己真正的需要。"
        ],
        [
            "經常分不清什麼是重要，什麼是不重要。", "因為無法知道自身的真實需要，經常用不必要的事物來取代真實需要；最重要的事情往往被留在了一天的最後時刻。",
            "經常處於中間者的位置，很難就問題作出決定，亦很難說「不」。", "壓抑身體的能量與怒火，即使到不能忍受時，也只會以間接的方法爆發出來。", "溫和友善，忍耐力強，怕與人爭鬥。",
            "表面上順從他人的意見，但內心還是會有所保留。"
        ],
        [
            "走向第三型，有清晰而明確之目標，對自我成長和發揮潛力感到深厚的興趣。他們將不再自滿，而是能夠控制自己的生活。在自我成長的意識下，他們變得比較有自信，能堅持自己的看法，同時也較獨立。"
        ],
        [
            "走向第六型，行為變得偏激，多疑過慮，怕大禍臨頭，怕被人陷害和欺騙，變得更加防守被動。"
        ],
        [
            "心胸開放。", "心平氣和。", "泰然自若。", "可愛，純真如小孩般。", "開心。", "有耐性，願意聆聽。"
        ],
        [
            "過於服從。", "倚靠別人決定。", "懶惰耽誤。", "不愛做決定、講自己意見，因為害怕與人有衝突，最後很多都不做，陽奉陰違。"
        ],
        [
            "無用無助。", "頑固。", "無方向。", "停滯不前，不做什麼事。", "麻木不仁。"
        ],
    ]

    private static let secZh: [[[String]]] = [secZh1, secZh2, secZh3, secZh4, secZh5, secZh6, secZh7, secZh8, secZh9]

    private static let secEn1: [[String]] = [
        [
            "As children they sensed they were not seen as perfect, and their attention went into making themselves into someone worth loving.",
            "They felt they were always under a critical eye, never affirmed for getting anything right, only told to do better.",
            "They may have had parents who were openly angry or critical, whose words carried blame and disapproval but no love.",
            "For some, they were the eldest child, expected to carry responsibility for younger siblings and to take the blame for them."
        ],
        [
            "They demand a great deal of themselves, and come across as impatient, tense, critical, controlling and self-righteous, with an irrepressible drive for perfection and a tendency to control everything around them.",
            "They suppress emotion, believing that swings of feeling will make them err. They work independently, hold firmly to principle, carry a strong sense of responsibility, and fill all their time with work.",
            "They accept only what is correct, and set aside any need that in their view fails to meet the proper standard.",
            "They treat their own standards as the rules, and believe 'everyone knows' those rules. They loathe those who break the rules and get away with it."
        ],
        [
            "They move towards Type Seven: they set down the stiff image, can laugh at themselves, become creative, willing to try new things and open to other people's views.",
            "When relaxed and at ease, the One takes on something of the Seven — light, easy-going, even able to throw all the rules aside."
        ],
        [
            "They move towards Type Four: emotional, changeable, melancholy, self-critical, at times self-absorbed and self-pitying, giving up on themselves, low and full of a sense of uselessness — yet still stubborn enough to see things through.",
            "Under pressure the One takes on a little of the Four, becoming very self-focused and insistent on personal feeling. This comes from feeling misunderstood, or from seeing too much that is unfair.",
            "On top of that, the One asks so much of themselves that failing their own standard can leave them melancholy and low. That repression can coil inside for years, which is why many Ones mistake themselves for Fours."
        ],
        [
            "Tolerant, reasonable, objective.",
            "Clear about right and wrong, high-minded, willing to reform things for the good of society.",
            "Highly self-disciplined; what they decide to do today never slips to tomorrow.",
            "Excellent judgement.", "Extremely high moral standards."
        ],
        [
            "Idealistic, strictly logical, perfectionistic.", "Afraid of making mistakes.",
            "Given to criticising others.", "Often wants to control or change others strictly.",
            "Sees things as black or white, with no middle ground."
        ],
        [
            "Intolerant, deluded, punishing.",
            "Self-righteous — always sure they are right and everyone else is wrong.",
            "Picks holes in everything.",
            "Hypocritical: full of high morals in speech, doing what will not bear daylight behind the scenes.",
            "Narrow-minded."
        ],
    ]

    private static let secEn2: [[String]] = [
        [
            "Most Helpers won love and safety in childhood by meeting other people's wishes, and so came to believe early that survival depends on other people's approval.",
            "They treat relationships as the most important condition of survival, so they work hard for support and acceptance and avoid opposition.",
            "They also change themselves without noticing, to fit in. They know how to behave in order to be welcomed, and so to be cared for."
        ],
        [
            "They seek other people's support and avoid their opposition, working hard to change themselves to fit.",
            "They see themselves as important, and take pride both in that importance and in meeting other people's needs.",
            "In a group they like to associate with strong figures, hoping for the protection of power and, through it, a stable place in the group.",
            "They are confused by the many roles they play to satisfy others: 'Every friend of mine sees me differently.' 'Which one is the real me?'",
            "They attach strongly to the 'successful man' or the 'outstanding woman'. But given time they return to who they really are — gentle, friendly, easy-going, tactful and reserved, glad to help."
        ],
        [
            "They move towards Type Four, and hold out to the end for what they themselves wish."
        ],
        [
            "They move towards Type Eight: overbearing and unreasonable, arrogant, wilful, forcing their own ideas onto others."
        ],
        [
            "Fair-minded, emotionally invested, magnanimous.",
            "Considerate — able to think for others and feel for their situation.",
            "Warm and approachable, well liked by everyone.",
            "Helps others with the warmth of a Mother Teresa."
        ],
        [
            "Flattering, possessive, self-sacrificing.",
            "Longs to be needed, and is often over-eager to help.",
            "Strongly possessive, wanting to own the other person entirely.",
            "Deeply jealous — unhappy even when a partner merely looks at someone else.",
            "Feels indispensable and craves return: having given, wants something back."
        ],
        [
            "Manipulative, coercive, feeling sacrificed.",
            "Full of complaint — resentful and critical when what they have done goes unacknowledged; overbearing, arrogant and wilful, forcing their own ideas onto others."
        ],
    ]

    private static let secEn3: [[String]] = [
        [
            "From childhood they believed that only winners deserve to be loved, and so they set their own feelings aside early, bent on earning the love they needed through outstanding performance.",
            "The purpose of their hard work is recognition — to be the best, and to win."
        ],
        [
            "Confident, ambitious, quick to act and full of enthusiasm. They perform well and get everything by their own ability.",
            "They can play the image of any social level convincingly, and at work they carry themselves as a success.",
            "They welcome competition, long to win, and care greatly about the image of themselves reflected in other people's eyes. However dull the job, work that achieves something is their favourite activity. They pay no attention to how they really feel, and so feel empty.",
            "They firmly believe personal worth lies in what one does rather than in who one is, and think others admire their results rather than themselves. They are optimistic by nature, and failure never shakes them."
        ],
        [
            "They move towards Type Six, giving themselves to others and affirming their own worth through that giving.",
            "They make a successful team leader: cultivated, capable, remarkably charismatic and loyal, using strategy well and never rushing — a rare talent in management and in leading a team."
        ],
        [
            "They move towards Type Nine, cutting themselves off from hostile feeling — with the result that they feel they are nothing at all. They go 'blank', the personality comes apart, and the emptiness inside stands fully exposed."
        ],
        [
            "Inner-directed, adaptable, driven.", "Self-confident.", "Full of energy and vitality.",
            "Shrewd.", "Very attractive, with real presence.", "Outstanding in achievement.",
            "Empathetic, able to build good relationships.", "A successful leader."
        ],
        [
            "Competitive, image-projecting, given to showing contempt.",
            "Strongly driven to win, always wanting to surpass others.",
            "Focused on packaging — and, spending so long on the packaging, neglecting substance and detail.",
            "Self-important, fond of boasting, talking things up beyond all measure.",
            "Calculating: the Three will stop at nothing for victory, and will set pride aside to make something of themselves."
        ],
        [
            "Opportunistic, saying one thing and meaning another, vengeful.",
            "Uses people, often seeing others as mere tools; does not mind being stepped on and is happy to step on others.",
            "Believes people exist only to be used; deeply jealous, always wanting to beat others.",
            "Will use any means to protect their image: when a subordinate does well, they claim the credit, and may even fire the subordinate. An unhealthy Three betrays others easily — they want only the achievement, and set morals and feelings aside."
        ],
    ]

    private static let secEn4: [[String]] = [
        [
            "Most have known abandonment, and carry a melancholy with them. At the core lie a sense of something missing and a self-esteem that keeps sinking.",
            "In their growing up there was always abandonment or something like it: parents separating, a long absence of a father's or a mother's love; or one parent appearing and disappearing from their life, which left them grieving.",
            "In adulthood the sense of lack does not go away. Something always feels lost, and the melancholy stays."
        ],
        [
            "Their feeling sits at one pole or the other: deep depression or high elation, because they tend to magnify their own emotion and overlook what they actually feel. They are very sensitive, and their mood moves easily.",
            "They often believe they have been hurt and appear helpless, yet refuse the help offered. In what they already have they see only the flaws; in what is out of reach they see only the merits. That reversal deepens the sense of abandonment and of lack.",
            "When someone else is in danger or in pain, they set their own troubles aside and support them completely.",
            "In difficulty they may sink low and even act wrongly."
        ],
        [
            "They move towards Type One: calmer and more rational, principled and objective in what they do, no longer ruled by a mood that will not hold still."
        ],
        [
            "They move towards Type Two: wilful on the path of love, clinging, capricious, strongly possessive, and prone to loss, depression and behaviour that will not settle."
        ],
        [
            "Self-aware, strongly individual, sensitive, compassionate.",
            "Highly creative, with a rich imagination.", "Finely attuned to what others feel.",
            "Sincere in feeling, true to what they feel.", "Expressive of who they are."
        ],
        [
            "Fantasising, over-conscious of self, detached.", "Quick to doubt themselves.",
            "Fragile in feeling.",
            "Because the Four is so self-absorbed, those around them often withheld approval from childhood on, criticising them as wilful or undisciplined. Used to being denied, they hold their own worth low and distrust themselves, while feeling that nobody understands them. When that stored resentment finally breaks out, nothing can contain it.",
            "Hence the Four's frequent displays of emotion. A Four child cries easily, and when feeling bad will hide in a corner, hoping that this withdrawal will draw an adult's attention. If the habit of producing fragility starts young, self-pity and self-indulgence follow in adulthood."
        ],
        [
            "Self-inhibiting, self-tormenting.", "Severely depressed, in very low spirits.",
            "Self-blaming and self-abasing, reproaching themselves as useless, hating themselves to the point of despair and feeling they have no value left in living."
        ],
    ]

    private static let secEn5: [[String]] = [
        [
            "The Investigator's inner life is like a heavily guarded castle. The lord of the castle rarely leaves, and watches the people outside from behind its high wall.",
            "They feel easily invaded — as though a crack had opened in the castle wall and their secrets were being stolen.",
            "Their defence is retreat: to minimise contact and to guard their private space as far as they can."
        ],
        [
            "They need privacy intensely, are inward and self-sufficient, and keep themselves as uninvolved as they can. When they feel threatened, the first line of defence is withdrawal.",
            "They do not show feeling. They over-emphasise self-control, holding their emotions in front of others and letting them out only when alone.",
            "They like to observe and to think coolly, but are silent and inward.",
            "They want to be able to predict what is going to happen.",
            "Widely read and learned, orderly in their thinking, understated in how they say things."
        ],
        [
            "They move towards Type Eight: they carry the bearing of a commander, dare to take risks, put ideas into practice and gladly press on to reach their aims. Courage and strategy come together in them, and they accept and care for others — a rare calibre of leader."
        ],
        [
            "They move towards Type Seven: unrealistic, admiring themselves in isolation, overstating things, daydreaming often and turning somewhat neurotic — all theory and no more, unable to settle on a move, unwilling to commit, and holding forth eloquently as the expert."
        ],
        [
            "Strong powers of observation.", "Strong powers of analysis.", "Strong curiosity.",
            "Clever and quick — the making of a scientist, a scholar, a doctor of their field."
        ],
        [
            "Detached in feeling.", "Answers one question in ten.",
            "A spectator in everything, analysing, unable to throw themselves in.",
            "Given to cold sarcasm.",
            "Follows only their own thinking in everything, rarely considering how others feel.",
            "Resists emotional involvement: ordinary conversation is fine, but the moment feeling enters they slip away."
        ],
        [
            "Escaping, cutting away from people, unseen as though gone to live in the mountains.",
            "Full of hostility, hating the world, even holding the whole of humanity to be evil and troublesome.",
            "Out of touch with reality, at a loss as to why much of what happens happens.",
            "Extreme nervous tension."
        ],
    ]

    private static let secEn6: [[String]] = [
        [
            "Unable to protect themselves as small children, they grew deeply suspicious, doubting other people's motives — above all those of anyone in authority.",
            "They tend to have lost their trust in authority. Most Loyalists say they were raised by authorities who did not deserve trust.",
            "There is a common background: a child who feels unable to protect themselves and can find no safe place to hide. Punishment or humiliation from a parent is the main cause of that lost trust, especially where the parent's attitude to the child kept changing without reason. Some Loyalists also say their family hid a secret nobody was allowed to speak of.",
            "The small Loyalist had to learn to predict a parent's mood, because those adults might well fly into a rage at the child with no visible warning."
        ],
        [
            "They take an extreme stance towards authority: either they submit or they rebel.",
            "In a team they are more likely to be a member than the leader, and they often speak up for those who are trodden on and treated unfairly.",
            "They give their whole heart to doing things for others, settle for how things are, and dislike moving to a new environment.",
            "Under pressure they perform remarkably well; in ideal conditions they lose their fighting spirit instead."
        ],
        [
            "They move towards Type Nine: able to let things take their course, trusting those around them, glad to be loyal to the group they belong to, and willing to set down their stiffness and their defences — more peaceful, more secure, more generous and far more relaxed than before."
        ],
        [
            "They move towards Type Three: workaholic, over-reactive, acting rashly and without care, stopping at nothing to reach their aim, and hurting those who once hurt them."
        ],
        [
            "Affirming of themselves.", "Warm and endearing.",
            "Holds that everyone is equal, and will not push anyone down.",
            "Trusts themselves and trusts others.", "Acts positively.",
            "Acts loyally and is worth trusting."
        ],
        [
            "Compliant, evasive.", "Afraid to decide.", "Attaches to authority.", "Irresolute.",
            "Stubborn and rebellious, agreeing on the surface while criticising others behind their backs."
        ],
        [
            "Extremely insecure.", "Deeply self-abasing.", "Blows problems out of proportion.",
            "Extremely anxious and unsettled.", "Masochistic."
        ],
    ]

    private static let secEn7: [[String]] = [
        [
            "The Enthusiast's childhood is full of good memories — an album of happy photographs. As a rule there is no pain in what they remember.",
            "Even when something bad happened around them, such as parents separating, it rarely left the Enthusiast with hatred or complaint."
        ],
        [
            "Even when something bad happens around them they do not produce negative feeling, because their attention moves of its own accord towards the positive memory.",
            "They are always full of energy, and will work hard at anything that interests them. They like having many options at once, with the consequence that they cannot throw themselves wholly into any one thing.",
            "They find it very hard to make a lasting commitment to a single thing.",
            "They like novelty and keep up with the trend; they dislike bearing pressure and fear negative feeling."
        ],
        [
            "They move towards Type Five: self-restrained, careful in thought, deciding only after observing and weighing things thoroughly. They give what they have deeply experienced back to their surroundings, and no longer fear that their happiness will be taken from them.",
            "With nothing particular required of them, comfortable and at ease, they take on the Five's character: they would rather avoid the crowd, go quiet, read comfortably at home or go and look at the sea and do nothing at all."
        ],
        [
            "They move towards Type One: autocratic, quick to anger, stubborn and demanding of people. If some person or thing seems able to help resolve their unhappiness, they will hold on to it and not let go.",
            "Under pressure the Seven fires up every defence at once, taking on the One's earnest, fault-finding spirit, only a little less rigorous. The difference is that the One is earnest in order to do better and to do right; the Seven is earnest in order to play."
        ],
        [
            "Many-talented.", "Quick-witted.", "Learns new things easily.", "Solves problems easily.",
            "Outgoing, philosophical, grateful.", "Highly spontaneous.", "Full of drive and warmth.",
            "Full of energy, with vitality running high."
        ],
        [
            "Given over to appetite.", "Playful and without restraint.",
            "Eating, drinking and amusement.", "Doing several things at once.",
            "Shallow — leaving the impression of knowing a little and pretending to know a lot.",
            "Over-active."
        ],
        [
            "Attacks and abuses others.", "Extreme loss of control.",
            "Greedy for pleasure and for show.",
            "Takes everything to the limit with nothing held back, loves the limelight and shows off.",
            "Acts impulsively, exaggerates, and is out of touch with what is practical."
        ],
    ]

    private static let secEn8: [[String]] = [
        [
            "From childhood they were taught that the strong are respected and the weak are rejected, and that they must rely on a hard exterior to survive.",
            "Even so, their world was always ruled by people taller and stronger than they were, people who tried to control their life.",
            "To protect themselves they set out to become the strong one or the leader, hoping to control the situation by their own capability."
        ],
        [
            "They appear as the strong one or the leader, wanting to control other powerful competitors and willing to take on any form of confrontation to defeat an opponent.",
            "They set strict demands to control anyone who might affect their life — while often breaking those same demands by their own conduct.",
            "They like to protect others, though it often comes out as help that hinders.",
            "When humiliated or hurt, thoughts of revenge arise.",
            "They pursue power, respect real strength, have a sense of justice, and like to be the 'big brother'."
        ],
        [
            "They move towards Type Two: a chivalrous heart with a tender side, generous and glad to help, holding ideals and aspirations, minded to relieve the world, willing to care for others sincerely and thoughtfully, and softening their own temper and impulsiveness with a smile and a loving heart."
        ],
        [
            "They move towards Type Five: stubborn and unyielding, drawing away from people, calculating about others, using their own reasoning to force people into line, and sometimes playing the expert.",
            "They begin to imagine things — that their enemies may band together against them — and feel unsafe, so that the one who feared nothing on earth becomes the one who fears everybody."
        ],
        [
            "Strongly self-confident.", "Action first.", "A natural leader.", "Brave and big-hearted."
        ],
        [
            "Protects only themselves.", "Subjective, individualistic, does not take advice.",
            "Likes to control people and to control the environment.",
            "Thinks too highly of themselves.",
            "Afraid of being hurt, and so often puts on the front of someone powerful and strong.",
            "Does not know how to face pressure, only how to push it away."
        ],
        [
            "Violent — like a tyrant.", "Merciless.", "Dictatorial.", "Wildly exaggerated.",
            "Destructive."
        ],
    ]

    private static let secEn9: [[String]] = [
        [
            "The Peacemaker felt overlooked as a child, and so formed the habit of overlooking what they themselves really need.",
            "One thing their childhoods share: nobody listened to their opinion, and they found that even showing anger directly did not make anyone take their thoughts seriously.",
            "Once they saw that their own claim carried no weight, all they could do was numb themselves, scatter their energy and let the mind forget them — which is why they so often cannot tell what they truly need."
        ],
        [
            "They often cannot tell what matters from what does not.",
            "Because they cannot know their own real need, they replace it with things that are not necessary; the most important task is often left to the last moment of the day.",
            "They are often in the middle position, finding it hard to decide an issue and hard to say no.",
            "They suppress the body's energy and its anger, and even when it becomes unbearable it comes out only indirectly.",
            "Gentle and friendly, with great endurance, afraid of fighting with anyone.",
            "They go along with other people's views on the surface, while holding something back inside."
        ],
        [
            "They move towards Type Three: clear and definite in their aims, deeply interested in their own growth and in realising their potential. They are no longer complacent but able to take charge of their life. With that awareness of growth they become more confident, able to hold to their own view, and more independent as well."
        ],
        [
            "They move towards Type Six: their behaviour turns extreme, suspicious and over-thought, fearing disaster is about to fall, fearing being framed and deceived, and growing more defensive and passive."
        ],
        [
            "Open-hearted.", "Calm and even-tempered.", "Composed and unruffled.",
            "Endearing, innocent as a child.", "Happy.", "Patient and willing to listen."
        ],
        [
            "Too compliant.", "Leans on others to decide.", "Lazy and given to putting things off.",
            "Dislikes deciding or voicing an opinion, for fear of conflict, so in the end much goes undone — agreeing to your face and doing otherwise behind your back."
        ],
        [
            "Useless and helpless.", "Obstinate.", "Without direction.",
            "At a standstill, doing nothing.", "Numb and unfeeling."
        ],
    ]

    private static let secEn: [[[String]]] = [secEn1, secEn2, secEn3, secEn4, secEn5, secEn6, secEn7, secEn8, secEn9]

    private static let secEs1: [[String]] = [
        [
            "De niños percibieron que no se les veía como perfectos, y su atención se volcó en convertirse en alguien digno de ser amado.",
            "Sentían estar siempre bajo una mirada crítica, sin que nunca se les reconociera haber hecho algo bien; solo se les pedía hacerlo mejor.",
            "Pudieron tener padres abiertamente enfadados o críticos, cuyas palabras traían reproche y desaprobación pero no amor.",
            "Algunos fueron el hijo o la hija mayor, de quien se esperaba que cargara con la responsabilidad de los hermanos menores y con la culpa por ellos."
        ],
        [
            "Se exigen muchísimo y se muestran impacientes, tensos, críticos, controladores y convencidos de tener razón, con un afán de perfección incontenible y tendencia a controlar todo lo que les rodea.",
            "Reprimen la emoción, creyendo que los vaivenes del sentimiento les harán errar. Trabajan de forma independiente, se aferran al principio, tienen un fuerte sentido de la responsabilidad y llenan todo su tiempo con el trabajo.",
            "Solo aceptan lo correcto y desatienden cualquier necesidad que a su juicio no cumpla el criterio adecuado.",
            "Toman sus propias normas por las reglas y creen que «todo el mundo las conoce». Detestan a quienes rompen las reglas y salen impunes."
        ],
        [
            "Se mueven hacia el Tipo Siete: dejan la imagen rígida, saben reírse de sí mismos, se vuelven creativos, dispuestos a probar cosas nuevas y abiertos a la opinión ajena.",
            "Relajado y a gusto, el Uno toma algo del Siete: ligero, despreocupado, capaz incluso de dejar de lado todas las reglas."
        ],
        [
            "Se mueven hacia el Tipo Cuatro: emocionales, cambiantes, melancólicos, autocríticos, a veces ensimismados y compadeciéndose de sí, abandonándose, hundidos y llenos de sensación de inutilidad; aun así, tercos hasta llevar las cosas al final.",
            "Bajo presión el Uno toma algo del Cuatro: se vuelve muy centrado en sí mismo e insiste en el sentimiento personal. Nace de sentirse incomprendido o de ver demasiada injusticia.",
            "Además, el Uno se exige tanto que no alcanzar su propio criterio puede dejarle melancólico y abatido. Esa represión puede enroscarse dentro durante años, y por eso muchos Unos se confunden con Cuatros."
        ],
        [
            "Tolerante, razonable, objetivo.",
            "Claro sobre el bien y el mal, de ideales altos, dispuesto a reformar por el progreso social.",
            "Muy autodisciplinado: lo que decide hacer hoy nunca pasa a mañana.",
            "Gran capacidad de juicio.", "Criterio moral altísimo."
        ],
        [
            "Idealista, de lógica estricta, perfeccionista.", "Teme equivocarse.",
            "Propenso a criticar a los demás.",
            "A menudo quiere controlar o cambiar a los demás con rigidez.",
            "Ve las cosas en blanco o negro, sin término medio."
        ],
        [
            "Intolerante, delirante, punitivo.",
            "Convencido de tener razón: siempre él acierta y los demás se equivocan.",
            "Le busca defectos a todo.",
            "Hipócrita: mucha moral en la boca y, a escondidas, lo que no resiste la luz del día.",
            "De miras estrechas."
        ],
    ]

    private static let secEs2: [[String]] = [
        [
            "La mayoría de los Ayudadores ganaron amor y seguridad en la infancia satisfaciendo los deseos ajenos, y llegaron pronto a creer que sobrevivir depende de la aprobación de otros.",
            "Tratan las relaciones como la condición más importante para sobrevivir, así que se esfuerzan por lograr apoyo y aceptación y evitan la oposición.",
            "También se modifican sin darse cuenta para encajar. Saben cómo comportarse para ser bien recibidos y así ser queridos."
        ],
        [
            "Buscan el apoyo ajeno y evitan la oposición, esforzándose por cambiarse para encajar.",
            "Se ven a sí mismos como importantes y se enorgullecen tanto de esa importancia como de atender las necesidades de otros.",
            "En grupo prefieren tratar con figuras fuertes, esperando la protección del poder y, con ella, un lugar estable en el grupo.",
            "Les confunden los muchos papeles que representan para satisfacer a otros: «Cada amigo mío me ve distinto». «¿Cuál es el yo verdadero?».",
            "Se apegan mucho al «hombre de éxito» o a la «mujer brillante». Pero con el tiempo vuelven a ser quienes son: suaves, amables, acomodaticios, discretos y contenidos, felices de ayudar."
        ],
        [
            "Se mueven hacia el Tipo Cuatro y sostienen hasta el final lo que ellos mismos desean."
        ],
        [
            "Se mueven hacia el Tipo Ocho: avasalladores y poco razonables, arrogantes, caprichosos, imponiendo sus ideas a los demás."
        ],
        [
            "Justo, entregado emocionalmente, magnánimo.",
            "Considerado: sabe ponerse en el lugar del otro y compadecer su situación.",
            "Cálido y accesible, querido por todos.", "Ayuda con el fervor de una Madre Teresa."
        ],
        [
            "Adulador, posesivo, sacrificado.",
            "Anhela que le necesiten y a menudo se muestra demasiado solícito.",
            "Muy posesivo: quiere poseer al otro por completo.",
            "Muy celoso: le disgusta incluso que su pareja mire a otra persona.",
            "Se siente imprescindible y ansía retribución: tras dar, espera recibir."
        ],
        [
            "Manipulador, coercitivo, con sensación de haberse sacrificado.",
            "Lleno de quejas: resentido y crítico cuando lo que ha hecho no se reconoce; avasallador, arrogante y caprichoso, imponiendo sus ideas a los demás."
        ],
    ]

    private static let secEs3: [[String]] = [
        [
            "Desde niños creyeron que solo los ganadores merecen ser amados, así que dejaron pronto de lado sus propios sentimientos, empeñados en ganarse con un desempeño brillante el amor que necesitaban.",
            "El fin de su esfuerzo es el reconocimiento: ser el mejor y ganar."
        ],
        [
            "Seguro, ambicioso, rápido para actuar y lleno de entusiasmo. Rinde bien y lo consigue todo por su propia capacidad.",
            "Sabe representar de forma convincente la imagen de cualquier estrato social, y en el trabajo se presenta como un triunfador.",
            "Acepta la competencia, ansía ganar y cuida mucho la imagen de sí reflejada en los ojos ajenos. Por aburrido que sea el trabajo, la tarea que logra algo es su actividad preferida. No atiende a lo que siente de verdad, y por eso se siente vacío.",
            "Cree firmemente que el valor personal está en lo que uno hace, no en lo que uno es, y piensa que los demás admiran sus resultados y no a él. Es optimista por carácter, y el fracaso nunca le afecta."
        ],
        [
            "Se mueven hacia el Tipo Seis, entregándose a los demás y afirmando su propio valor mediante esa entrega.",
            "Resultan líderes de equipo exitosos: cultivados, capaces, notablemente carismáticos y leales, que usan bien la estrategia y nunca se precipitan; un talento raro para la gestión y para dirigir un equipo."
        ],
        [
            "Se mueven hacia el Tipo Nueve, separándose del sentimiento hostil, con el resultado de que sienten que no son nada. Se quedan «en blanco», la personalidad se deshace y el vacío interior queda del todo al descubierto."
        ],
        [
            "Guiado por dentro, adaptable, con empuje.", "Seguro de sí.",
            "Lleno de energía y vitalidad.", "Perspicaz.", "Muy atractivo, con verdadera presencia.",
            "Sobresaliente en logros.", "Empático, capaz de construir buenas relaciones.",
            "Un líder exitoso."
        ],
        [
            "Competitivo, proyector de imagen, propenso a mostrar desdén.",
            "Con fuerte afán de ganar, siempre queriendo superar a los demás.",
            "Centrado en el envoltorio y, por dedicarle tanto tiempo, descuida el fondo y el detalle.",
            "Engreído, aficionado a jactarse, exagerando sin medida.",
            "Calculador: el Tres no se detiene ante nada por la victoria y deja el orgullo a un lado para llegar a ser alguien."
        ],
        [
            "Oportunista, dice una cosa y piensa otra, vengativo.",
            "Utiliza a la gente, ve a menudo a los demás como meras herramientas; no le importa que le pisen y le gusta pisar.",
            "Cree que las personas solo existen para ser usadas; muy celoso, siempre quiere ganar a otros.",
            "Usará cualquier medio para proteger su imagen: si un subordinado hace algo bien, se apunta el mérito e incluso puede despedirlo. Un Tres insano traiciona con facilidad: solo quiere el logro y deja de lado moral y sentimientos."
        ],
    ]

    private static let secEs4: [[String]] = [
        [
            "Casi todos han conocido el abandono y llevan consigo una melancolía. En el centro están la sensación de que falta algo y una autoestima que no deja de bajar.",
            "En su crecimiento hubo siempre abandono o algo parecido: padres que se separan, una larga ausencia del amor paterno o materno; o uno de los padres que aparece y desaparece de su vida, lo que les dejó apenados.",
            "De adultos, esa sensación de carencia no desaparece. Algo se siente siempre perdido, y la melancolía permanece."
        ],
        [
            "Su sentimiento se sitúa en un polo o en el otro: depresión profunda o euforia alta, porque tienden a magnificar su propia emoción y a pasar por alto lo que de verdad sienten. Son muy sensibles y su ánimo se mueve con facilidad.",
            "Suelen creerse heridos y parecen indefensos, pero rechazan la ayuda que se les ofrece. En lo que ya tienen solo ven defectos; en lo inalcanzable solo ven virtudes. Ese vuelco ahonda la sensación de abandono y de carencia.",
            "Cuando otro corre peligro o sufre, dejan de lado sus propios problemas y le apoyan por entero.",
            "En la dificultad pueden hundirse e incluso obrar mal."
        ],
        [
            "Se mueven hacia el Tipo Uno: más calmados y racionales, con principios y objetividad en lo que hacen, ya no gobernados por un ánimo que no se está quieto."
        ],
        [
            "Se mueven hacia el Tipo Dos: obstinados en el camino del amor, pegajosos, caprichosos, muy posesivos, y propensos a la pérdida, la depresión y una conducta que no se asienta."
        ],
        [
            "Consciente de sí, de personalidad marcada, sensible, compasivo.",
            "Muy creativo, de imaginación rica.", "Finamente atento a lo que sienten los demás.",
            "Sincero en el sentir, fiel a lo que siente.", "Expresivo de lo que es."
        ],
        [
            "Fantasioso, excesivamente consciente de sí, desapegado.", "Pronto a dudar de sí mismo.",
            "Frágil en el sentimiento.",
            "Como el Cuatro es tan ensimismado, quienes le rodeaban a menudo le negaron aprobación desde la infancia, criticándole por caprichoso o indisciplinado. Acostumbrado a que le nieguen, tiene su valor en poco y desconfía de sí, mientras siente que nadie le entiende. Cuando ese resentimiento acumulado estalla, nada puede contenerlo.",
            "De ahí las frecuentes muestras de emoción del Cuatro. El niño Cuatro llora con facilidad y, cuando se siente mal, se esconde en un rincón, esperando que ese retiro atraiga la atención de un adulto. Si el hábito de fabricar fragilidad empieza pronto, de adulto vendrán la autocompasión y el desenfreno."
        ],
        [
            "Autoinhibido, autotorturado.", "Gravemente deprimido, de ánimo pésimo.",
            "Culpándose y rebajándose, reprochándose ser un inútil, odiándose hasta la desesperación y sintiendo que ya no vale la pena vivir."
        ],
    ]

    private static let secEs5: [[String]] = [
        [
            "La vida interior del Investigador es como un castillo bien guardado. El señor del castillo rara vez sale y observa a la gente de fuera desde detrás de su alto muro.",
            "Se sienten fácilmente invadidos, como si se hubiera abierto una grieta en el muro y les robaran sus secretos.",
            "Su defensa es la retirada: reducir al mínimo el contacto y proteger cuanto puedan su espacio privado."
        ],
        [
            "Necesitan intensamente intimidad, son interiores y autosuficientes, y se mantienen tan al margen como pueden. Ante una amenaza, la primera línea de defensa es retirarse.",
            "No muestran el sentimiento. Insisten en exceso en el autocontrol: contienen la emoción ante los demás y solo la dejan salir a solas.",
            "Les gusta observar y pensar con frialdad, pero son callados e interiores.",
            "Quieren poder predecir lo que va a ocurrir.",
            "Muy leídos y cultos, ordenados en el pensar, contenidos al expresarse."
        ],
        [
            "Se mueven hacia el Tipo Ocho: tienen porte de comandante, se atreven a arriesgar, llevan las ideas a la práctica y persiguen con gusto sus metas. Valor y estrategia se juntan en ellos, y aceptan y cuidan a los demás: una talla de líder poco común."
        ],
        [
            "Se mueven hacia el Tipo Siete: poco realistas, admirándose en soledad, exagerando, soñando despiertos a menudo y volviéndose algo neuróticos; pura teoría, incapaces de decidirse, sin querer comprometerse y perorando con elocuencia como si fueran el experto."
        ],
        [
            "Gran capacidad de observación.", "Gran capacidad de análisis.", "Gran curiosidad.",
            "Inteligente y rápido: madera de científico, de erudito, de doctor en su campo."
        ],
        [
            "Desapegado en el sentimiento.", "Responde a una de cada diez preguntas.",
            "Espectador en todo, analizando, incapaz de entregarse.", "Propenso al sarcasmo frío.",
            "Sigue solo su propio criterio en todo, sin apenas considerar lo que sienten los demás.",
            "Se resiste a implicarse emocionalmente: la conversación corriente no le supone problema, pero en cuanto entra el sentimiento se escabulle."
        ],
        [
            "Huyendo, apartándose de la gente, sin dejarse ver, como quien se retira a la montaña.",
            "Lleno de hostilidad, odiando al mundo, llegando a tener a toda la humanidad por malvada y molesta.",
            "Desconectado de la realidad, sin entender por qué ocurre gran parte de lo que ocurre.",
            "Tensión nerviosa extrema."
        ],
    ]

    private static let secEs6: [[String]] = [
        [
            "Incapaces de protegerse de pequeños, se volvieron muy desconfiados, dudando de los motivos ajenos, sobre todo de los de cualquier autoridad.",
            "Suelen haber perdido la confianza en la autoridad. La mayoría de los Leales dicen haber sido criados por autoridades que no merecían confianza.",
            "Hay un trasfondo común: un niño que se siente incapaz de protegerse y no encuentra escondite seguro. El castigo o la humillación de un padre es la causa principal de esa pérdida de confianza, sobre todo cuando la actitud del padre hacia el niño cambiaba sin razón. Algunos Leales cuentan además que su familia ocultaba un secreto del que nadie podía hablar.",
            "El pequeño Leal tuvo que aprender a predecir el ánimo de sus padres, porque aquellos adultos bien podían montar en cólera contra el niño sin señal visible alguna."
        ],
        [
            "Adoptan una postura extrema ante la autoridad: o se someten o se rebelan.",
            "En un equipo es más probable que sean miembros que líderes, y a menudo hablan por quienes son pisoteados y tratados injustamente.",
            "Ponen todo el corazón en hacer cosas por otros, se conforman con lo que hay y no les gusta cambiar de entorno.",
            "Bajo presión rinden extraordinariamente bien; en condiciones ideales, en cambio, pierden el espíritu de lucha."
        ],
        [
            "Se mueven hacia el Tipo Nueve: capaces de dejar que las cosas sigan su curso, confiando en los suyos, contentos de ser leales al grupo al que pertenecen y dispuestos a soltar su rigidez y sus defensas; más serenos, más seguros, más generosos y mucho más relajados que antes."
        ],
        [
            "Se mueven hacia el Tipo Tres: adictos al trabajo, hiperreactivos, obrando con precipitación y descuido, sin detenerse ante nada para lograr su fin y hiriendo a quienes les hirieron."
        ],
        [
            "Se afirma a sí mismo.", "Cálido y entrañable.",
            "Sostiene que todos son iguales y no oprime a nadie.",
            "Confía en sí y confía en los demás.", "Actúa con decisión.",
            "Actúa con lealtad y es digno de confianza."
        ],
        [
            "Sumiso, evasivo.", "Teme decidir.", "Se apega a la autoridad.", "Irresoluto.",
            "Terco y rebelde: asiente por fuera mientras critica a otros por detrás."
        ],
        [
            "Extremadamente inseguro.", "Con fuerte complejo de inferioridad.",
            "Exagera los problemas.", "Extremadamente ansioso e inquieto.", "Masoquista."
        ],
    ]

    private static let secEs7: [[String]] = [
        [
            "La infancia del Entusiasta está llena de buenos recuerdos: un álbum de fotografías felices. Por lo general no hay dolor en lo que recuerda.",
            "Aun cuando ocurriera algo malo a su alrededor, como la separación de sus padres, rara vez dejó en el Entusiasta odio ni queja."
        ],
        [
            "Aun cuando ocurre algo malo a su alrededor no generan sentimiento negativo, porque su atención se desplaza por sí sola hacia el recuerdo positivo.",
            "Siempre están llenos de energía y trabajarán duro en lo que les interese. Les gusta tener muchas opciones a la vez, con la consecuencia de no poder entregarse del todo a ninguna.",
            "Les cuesta muchísimo comprometerse de forma duradera con una sola cosa.",
            "Les gusta la novedad y siguen la moda; no les gusta soportar presión y temen el sentimiento negativo."
        ],
        [
            "Se mueven hacia el Tipo Cinco: contenidos, cuidadosos al pensar, deciden solo tras observar y sopesar a fondo. Devuelven al entorno lo que han vivido hondamente y ya no temen que les arrebaten su alegría.",
            "Sin nada concreto que se les exija, cómodos y a gusto, toman el carácter del Cinco: prefieren evitar la multitud, callarse, leer tranquilamente en casa o ir a mirar el mar sin hacer nada."
        ],
        [
            "Se mueven hacia el Tipo Uno: autoritarios, prontos a la ira, tercos y exigentes con la gente. Si alguna persona o cosa parece poder resolver su infelicidad, se aferran a ella y no la sueltan.",
            "Bajo presión el Siete dispara de golpe todas sus defensas y adopta el espíritu serio y quisquilloso del Uno, solo que algo menos riguroso. La diferencia es que el Uno es serio para hacerlo mejor y hacerlo bien; el Siete lo es para jugar."
        ],
        [
            "De muchos talentos.", "De rápido ingenio.", "Aprende cosas nuevas con facilidad.",
            "Resuelve problemas con facilidad.", "Extrovertido, filosófico, agradecido.",
            "Muy espontáneo.", "Lleno de empuje y calor.", "Lleno de energía, con la vitalidad alta."
        ],
        [
            "Entregado al apetito.", "Juguetón y sin freno.", "Comer, beber y divertirse.",
            "Hacer varias cosas a la vez.",
            "Superficial: da la impresión de saber poco y aparentar mucho.", "Hiperactivo."
        ],
        [
            "Ataca e insulta a los demás.", "Pérdida extrema de control.",
            "Ávido de placer y de ostentación.",
            "Lleva todo al límite sin reservarse nada, ama el protagonismo y se luce.",
            "Actúa por impulso, exagera y pierde el sentido de lo práctico."
        ],
    ]

    private static let secEs8: [[String]] = [
        [
            "Desde niños se les inculcó que al fuerte se le respeta y al débil se le rechaza, y que debían apoyarse en una coraza dura para sobrevivir.",
            "Aun así, su mundo siempre estuvo gobernado por gente más alta y más fuerte que ellos, gente que intentaba controlar su vida.",
            "Para protegerse se propusieron ser el fuerte o el líder, esperando dominar la situación con su propia capacidad."
        ],
        [
            "Se presentan como el fuerte o el líder, queriendo controlar a otros competidores poderosos y dispuestos a cualquier forma de enfrentamiento para vencer al rival.",
            "Imponen exigencias estrictas para controlar a quien pueda afectar su vida, mientras que a menudo rompen ellos mismos esas exigencias con su conducta.",
            "Les gusta proteger a los demás, aunque a menudo su ayuda estorba.",
            "Cuando se les humilla o hiere, surgen ideas de venganza.",
            "Persiguen el poder, respetan la fuerza real, tienen sentido de la justicia y les gusta hacer de «hermano mayor»."
        ],
        [
            "Se mueven hacia el Tipo Dos: corazón caballeroso con un lado tierno, generoso y contento de ayudar, con ideales y aspiraciones, dispuesto a aliviar al mundo, capaz de cuidar de otros con sinceridad y delicadeza, y de suavizar su propio genio e impulsividad con una sonrisa y un corazón amoroso."
        ],
        [
            "Se mueven hacia el Tipo Cinco: tercos e inflexibles, apartándose de la gente, calculadores con los demás, usando su propio razonamiento para forzar a otros y a veces haciéndose pasar por expertos.",
            "Empiezan a imaginar cosas —que sus enemigos podrían unirse contra ellos— y se sienten inseguros, de modo que quien no temía a nada acaba temiendo a todo el mundo."
        ],
        [
            "Muy seguro de sí.", "La acción primero.", "Líder por naturaleza.",
            "Valiente y de gran corazón."
        ],
        [
            "Solo se protege a sí mismo.", "Subjetivo, individualista, no acepta consejos.",
            "Le gusta controlar a la gente y al entorno.", "Se tiene en demasiada estima.",
            "Teme salir herido y por eso finge a menudo ser alguien poderoso y fuerte.",
            "No sabe afrontar la presión, solo apartarla."
        ],
        [
            "Violento, como un tirano.", "Despiadado.", "Dictatorial.", "Desmesurado.", "Destructivo."
        ],
    ]

    private static let secEs9: [[String]] = [
        [
            "El Pacificador se sintió pasado por alto de niño, y así formó el hábito de pasar por alto lo que él mismo necesita de verdad.",
            "Algo comparten sus infancias: nadie escuchaba su opinión, y descubrió que ni siquiera mostrar enfado directamente hacía que alguien tomara en serio lo que pensaba.",
            "Al ver que su propia reclamación no pesaba, solo pudo adormecerse, dispersar su energía y dejar que la mente le olvidara, y por eso a menudo no sabe qué necesita realmente."
        ],
        [
            "A menudo no distinguen lo importante de lo que no lo es.",
            "Como no pueden conocer su verdadera necesidad, la sustituyen por cosas innecesarias; lo más importante suele quedar para el último momento del día.",
            "Suelen ocupar la posición intermedia, les cuesta decidir un asunto y les cuesta decir que no.",
            "Reprimen la energía del cuerpo y su ira, y aun cuando se vuelve insoportable solo sale de forma indirecta.",
            "Suaves y amables, de gran aguante, temerosos de pelear con nadie.",
            "Por fuera siguen la opinión ajena, mientras por dentro se reservan algo."
        ],
        [
            "Se mueven hacia el Tipo Tres: claros y definidos en sus metas, profundamente interesados en su propio crecimiento y en desarrollar su potencial. Dejan de ser complacientes y pasan a gobernar su vida. Con esa conciencia de crecimiento se vuelven más seguros, capaces de sostener su propia opinión y también más independientes."
        ],
        [
            "Se mueven hacia el Tipo Seis: su conducta se vuelve extrema, suspicaz y sobrepensada, temiendo que caiga la desgracia, temiendo ser incriminados y engañados, y volviéndose más defensivos y pasivos."
        ],
        [
            "De corazón abierto.", "Sereno y de buen talante.", "Aplomado e imperturbable.",
            "Entrañable, inocente como un niño.", "Feliz.", "Paciente y dispuesto a escuchar."
        ],
        [
            "Demasiado sumiso.", "Se apoya en otros para decidir.", "Perezoso y dado a aplazar.",
            "No le gusta decidir ni dar su opinión, por miedo al conflicto, así que al final mucho queda sin hacer: asiente de cara y obra al revés por detrás."
        ],
        [
            "Inútil y desvalido.", "Obstinado.", "Sin rumbo.", "Estancado, sin hacer nada.",
            "Insensible y embotado."
        ],
    ]

    private static let secEs: [[[String]]] = [secEs1, secEs2, secEs3, secEs4, secEs5, secEs6, secEs7, secEs8, secEs9]

    private static let secIt1: [[String]] = [
        [
            "Da bambini percepirono di non essere visti come perfetti, e la loro attenzione andò tutta nel rendersi qualcuno degno di essere amato.",
            "Si sentivano sempre sotto uno sguardo critico, senza mai vedersi riconosciuto nulla di giusto; veniva solo chiesto loro di fare meglio.",
            "Possono aver avuto genitori apertamente arrabbiati o critici, le cui parole portavano rimprovero e disapprovazione ma non amore.",
            "Alcuni erano il figlio o la figlia maggiore, da cui ci si aspettava che si assumesse la responsabilità dei fratelli minori e ne portasse le colpe."
        ],
        [
            "Pretendono moltissimo da sé e appaiono impazienti, tesi, critici, controllanti e convinti di avere ragione, con una spinta incontenibile alla perfezione e la tendenza a controllare tutto ciò che li circonda.",
            "Reprimono l'emozione, credendo che gli sbalzi di sentimento li facciano sbagliare. Lavorano in modo indipendente, tengono fermo il principio, hanno un forte senso di responsabilità e riempiono di lavoro tutto il loro tempo.",
            "Accettano solo ciò che è corretto e mettono da parte qualunque bisogno che a loro avviso non risponda allo standard giusto.",
            "Considerano i propri criteri come le regole e credono che «tutti le conoscano». Detestano chi infrange le regole e la fa franca."
        ],
        [
            "Si muovono verso il Tipo Sette: depongono l'immagine rigida, sanno ridere di sé, diventano creativi, disposti a provare cose nuove e aperti al parere altrui.",
            "Rilassato e a suo agio, l'Uno prende qualcosa del Sette: leggero, disinvolto, capace perfino di mettere da parte ogni regola."
        ],
        [
            "Si muovono verso il Tipo Quattro: emotivi, mutevoli, malinconici, autocritici, a volte ripiegati su di sé e compassionevoli verso di sé, arrendevoli, abbattuti e pieni di un senso di inutilità; eppure tenaci fino a portare le cose a termine.",
            "Sotto pressione l'Uno prende un po' del Quattro: diventa molto centrato su di sé e insiste sul sentimento personale. Nasce dal sentirsi incompreso o dal vedere troppe ingiustizie.",
            "In più l'Uno pretende tanto da sé che il non raggiungere il proprio standard può lasciarlo malinconico e avvilito. Quella repressione può attorcigliarsi dentro per anni, ed è per questo che molti Uno si scambiano per Quattro."
        ],
        [
            "Tollerante, ragionevole, obiettivo.",
            "Chiaro sul bene e sul male, di ideali alti, disposto a riformare per il progresso sociale.",
            "Molto autodisciplinato: ciò che decide di fare oggi non slitta mai a domani.",
            "Grande capacità di giudizio.", "Criterio morale altissimo."
        ],
        [
            "Idealista, di logica rigorosa, perfezionista.", "Teme di sbagliare.",
            "Incline a criticare gli altri.",
            "Spesso vuole controllare o cambiare gli altri con rigidità.",
            "Vede le cose in bianco o nero, senza vie di mezzo."
        ],
        [
            "Intollerante, delirante, punitivo.",
            "Convinto di avere ragione: ha sempre ragione lui e torto gli altri.",
            "Cerca il pelo nell'uovo in ogni cosa.",
            "Ipocrita: molta morale a parole e, di nascosto, ciò che non regge la luce del giorno.",
            "Di vedute ristrette."
        ],
    ]

    private static let secIt2: [[String]] = [
        [
            "La maggior parte dei Donatori conquistò amore e sicurezza nell'infanzia soddisfacendo i desideri altrui, e arrivò presto a credere che sopravvivere dipenda dall'approvazione degli altri.",
            "Considerano le relazioni la condizione più importante per sopravvivere, quindi si adoperano per ottenere sostegno e accettazione ed evitano l'opposizione.",
            "Si modificano anche senza accorgersene, per adattarsi. Sanno come comportarsi per essere ben accolti e così essere amati."
        ],
        [
            "Cercano il sostegno altrui ed evitano l'opposizione, sforzandosi di cambiarsi per adattarsi.",
            "Si considerano importanti e sono fieri sia di quell'importanza sia del soddisfare i bisogni degli altri.",
            "In gruppo preferiscono frequentare figure forti, sperando nella protezione del potere e, tramite essa, in un posto stabile nel gruppo.",
            "Li confondono i molti ruoli che recitano per accontentare gli altri: «Ogni mio amico mi vede diverso». «Qual è il vero io?».",
            "Si legano molto all'«uomo di successo» o alla «donna brillante». Ma col tempo tornano a essere ciò che sono: miti, amichevoli, accomodanti, discreti e riservati, contenti di aiutare."
        ],
        [
            "Si muovono verso il Tipo Quattro e tengono duro fino in fondo per ciò che desiderano loro."
        ],
        [
            "Si muovono verso il Tipo Otto: prepotenti e irragionevoli, arroganti, capricciosi, imponendo agli altri le proprie idee."
        ],
        [
            "Giusto, coinvolto emotivamente, magnanimo.",
            "Premuroso: sa mettersi nei panni altrui e comprenderne la situazione.",
            "Caloroso e avvicinabile, benvoluto da tutti.", "Aiuta con l'ardore di una Madre Teresa."
        ],
        [
            "Adulatore, possessivo, sacrificale.",
            "Desidera essere necessario e spesso si mostra troppo sollecito.",
            "Molto possessivo: vuole possedere l'altro per intero.",
            "Molto geloso: si dispiace anche solo se il partner guarda un'altra persona.",
            "Si sente indispensabile e brama la ricompensa: dopo aver dato, vuole ricevere."
        ],
        [
            "Manipolatore, coercitivo, con la sensazione di essersi sacrificato.",
            "Pieno di lamentele: risentito e critico quando ciò che ha fatto non viene riconosciuto; prepotente, arrogante e capriccioso, impone agli altri le proprie idee."
        ],
    ]

    private static let secIt3: [[String]] = [
        [
            "Fin da bambini credettero che solo i vincitori meritino di essere amati, e misero presto da parte i propri sentimenti, decisi a guadagnarsi con prestazioni eccellenti l'amore di cui avevano bisogno.",
            "Lo scopo del loro impegno è il riconoscimento: essere i migliori e vincere."
        ],
        [
            "Sicuro, ambizioso, rapido nell'agire e pieno di entusiasmo. Rende bene e ottiene tutto con le proprie capacità.",
            "Sa interpretare in modo convincente l'immagine di qualsiasi ceto, e sul lavoro si presenta da vincente.",
            "Accetta la competizione, brama la vittoria e tiene moltissimo all'immagine di sé riflessa negli occhi altrui. Per quanto noioso sia il lavoro, il compito che ottiene qualcosa è la sua attività preferita. Non bada a ciò che prova davvero, e perciò si sente vuoto.",
            "Crede fermamente che il valore personale stia in ciò che si fa e non in ciò che si è, e pensa che gli altri ammirino i suoi risultati e non lui. È ottimista di carattere, e il fallimento non lo scalfisce mai."
        ],
        [
            "Si muovono verso il Tipo Sei, donandosi agli altri e affermando il proprio valore attraverso quel dono.",
            "Diventano leader di squadra di successo: coltivati, capaci, straordinariamente carismatici e leali, sanno usare la strategia e non hanno mai fretta; un talento raro nella gestione e nella guida di un gruppo."
        ],
        [
            "Si muovono verso il Tipo Nove, staccandosi dal sentimento ostile, con il risultato di sentire di non essere nulla. Restano «in bianco», la personalità si disfa e il vuoto interiore resta del tutto scoperto."
        ],
        [
            "Guidato dall'interno, adattabile, motivato.", "Sicuro di sé.",
            "Pieno di energia e vitalità.", "Perspicace.", "Molto attraente, con vera presenza.",
            "Eccellente nei risultati.", "Empatico, capace di costruire buone relazioni.",
            "Un leader di successo."
        ],
        [
            "Competitivo, proiettato sull'immagine, incline a mostrare disprezzo.",
            "Con forte spinta a vincere, sempre desideroso di superare gli altri.",
            "Concentrato sulla confezione e, dedicandovi tanto tempo, trascura sostanza e dettaglio.",
            "Presuntuoso, incline a vantarsi, gonfiando le cose oltre misura.",
            "Calcolatore: il Tre non si ferma davanti a nulla per la vittoria e mette da parte l'orgoglio per affermarsi."
        ],
        [
            "Opportunista, dice una cosa e ne pensa un'altra, vendicativo.",
            "Usa le persone, vede spesso gli altri come semplici strumenti; non gli importa di essere calpestato e ama calpestare.",
            "Crede che le persone esistano solo per essere usate; molto geloso, vuole sempre battere gli altri.",
            "Userà ogni mezzo per proteggere la propria immagine: se un sottoposto fa bene, si prende il merito e può perfino licenziarlo. Un Tre malsano tradisce facilmente: vuole solo il risultato e mette da parte morale e sentimenti."
        ],
    ]

    private static let secIt4: [[String]] = [
        [
            "Quasi tutti hanno conosciuto l'abbandono e portano con sé una malinconia. Al centro stanno la sensazione che manchi qualcosa e un'autostima che continua a calare.",
            "Nella loro crescita ci fu sempre abbandono o qualcosa di simile: genitori che si separano, una lunga assenza dell'amore paterno o materno; oppure un genitore che appare e scompare dalla loro vita, cosa che li lasciò addolorati.",
            "Da adulti quella sensazione di mancanza non se ne va. Qualcosa sembra sempre perduto, e la malinconia resta."
        ],
        [
            "Il loro sentire sta a un polo o all'altro: depressione profonda o euforia alta, perché tendono a ingigantire la propria emozione e a trascurare ciò che davvero provano. Sono molto sensibili e il loro umore si muove facilmente.",
            "Spesso si credono feriti e appaiono indifesi, ma rifiutano l'aiuto offerto. In ciò che già hanno vedono solo i difetti; in ciò che è irraggiungibile vedono solo i pregi. Quel rovesciamento approfondisce il senso di abbandono e di mancanza.",
            "Quando un altro è in pericolo o soffre, mettono da parte i propri guai e lo sostengono totalmente.",
            "Nella difficoltà possono abbattersi e persino agire male."
        ],
        [
            "Si muovono verso il Tipo Uno: più calmi e razionali, con principi e obiettività in ciò che fanno, non più governati da un umore che non sta fermo."
        ],
        [
            "Si muovono verso il Tipo Due: ostinati sulla via dell'amore, appiccicosi, capricciosi, molto possessivi, e inclini alla perdita, alla depressione e a una condotta che non si assesta."
        ],
        [
            "Consapevole di sé, di forte personalità, sensibile, compassionevole.",
            "Molto creativo, di ricca immaginazione.",
            "Finemente attento a ciò che gli altri provano.",
            "Sincero nel sentire, fedele a ciò che prova.", "Espressivo di ciò che è."
        ],
        [
            "Fantasioso, eccessivamente consapevole di sé, distaccato.", "Pronto a dubitare di sé.",
            "Fragile nel sentimento.",
            "Poiché il Quattro è così ripiegato su di sé, chi gli stava intorno spesso gli negò approvazione fin dall'infanzia, criticandolo come capriccioso o indisciplinato. Abituato a essere negato, tiene basso il proprio valore e diffida di sé, mentre sente che nessuno lo capisce. Quando quel risentimento accumulato esplode, nulla può contenerlo.",
            "Da qui le frequenti manifestazioni emotive del Quattro. Il bambino Quattro piange facilmente e, quando sta male, si nasconde in un angolo, sperando che quel ritiro attiri l'attenzione di un adulto. Se l'abitudine di fabbricare fragilità comincia presto, da adulto arriveranno autocommiserazione e sregolatezza."
        ],
        [
            "Autoinibito, autotormentato.", "Gravemente depresso, di umore pessimo.",
            "Si colpevolizza e si svaluta, si rimprovera di essere inutile, si odia fino alla disperazione e sente di non avere più valore nel vivere."
        ],
    ]

    private static let secIt5: [[String]] = [
        [
            "La vita interiore dell'Investigatore è come un castello ben sorvegliato. Il signore del castello esce di rado e osserva la gente di fuori da dietro l'alto muro.",
            "Si sentono facilmente invasi, come se nel muro si fosse aperta una crepa e i loro segreti venissero rubati.",
            "La loro difesa è la ritirata: ridurre al minimo il contatto e proteggere quanto possibile il proprio spazio privato."
        ],
        [
            "Hanno un bisogno intenso di intimità, sono interiori e autosufficienti, e si tengono fuori quanto possono. Di fronte a una minaccia, la prima linea di difesa è ritirarsi.",
            "Non mostrano il sentimento. Insistono troppo sull'autocontrollo: trattengono l'emozione davanti agli altri e la lasciano uscire solo da soli.",
            "Amano osservare e pensare con freddezza, ma sono silenziosi e interiori.",
            "Vogliono poter prevedere ciò che accadrà.",
            "Molto letti e colti, ordinati nel pensiero, sobri nell'esprimersi."
        ],
        [
            "Si muovono verso il Tipo Otto: hanno il portamento di un comandante, osano rischiare, traducono le idee in pratica e perseguono con piacere i propri obiettivi. Coraggio e strategia si uniscono in loro, e accettano e si prendono cura degli altri: una statura di leader rara."
        ],
        [
            "Si muovono verso il Tipo Sette: poco realistici, si ammirano in solitudine, esagerano, fantasticano spesso e diventano un po' nevrotici; tutta teoria, incapaci di decidersi, non disposti a impegnarsi, e disquisiscono con eloquenza come se fossero l'esperto."
        ],
        [
            "Grande capacità di osservazione.", "Grande capacità di analisi.", "Grande curiosità.",
            "Intelligente e pronto: stoffa da scienziato, da studioso, da dottore nel proprio campo."
        ],
        [
            "Distaccato nel sentimento.", "Risponde a una domanda su dieci.",
            "Spettatore in tutto, analizza, incapace di buttarsi.", "Incline al sarcasmo freddo.",
            "Segue in tutto solo il proprio pensiero, curandosi assai poco di ciò che gli altri provano.",
            "Resiste al coinvolgimento emotivo: la conversazione ordinaria non è un problema, ma appena entra il sentimento si sottrae."
        ],
        [
            "Fugge, si taglia fuori dalle persone, non si fa vedere come chi si ritira in montagna.",
            "Pieno di ostilità, odia il mondo, arriva a ritenere l'intera umanità malvagia e fastidiosa.",
            "Scollegato dalla realtà, non capisce perché accada gran parte di ciò che accade.",
            "Tensione nervosa estrema."
        ],
    ]

    private static let secIt6: [[String]] = [
        [
            "Incapaci di proteggersi da piccoli, divennero molto sospettosi, dubitando dei moventi altrui, soprattutto di quelli di chi ha autorità.",
            "Tendono ad aver perso la fiducia nell'autorità. La maggior parte dei Leali dice di essere stata cresciuta da autorità che non meritavano fiducia.",
            "C'è uno sfondo comune: un bambino che si sente incapace di proteggersi e non trova un nascondiglio sicuro. La punizione o l'umiliazione da parte di un genitore è la causa principale di quella fiducia perduta, soprattutto quando l'atteggiamento del genitore verso il bambino cambiava senza ragione. Alcuni Leali raccontano inoltre che la loro famiglia nascondeva un segreto di cui nessuno poteva parlare.",
            "Il piccolo Leale dovette imparare a prevedere l'umore dei genitori, perché quegli adulti potevano benissimo infuriarsi contro il bambino senza alcun segnale visibile."
        ],
        [
            "Assumono una posizione estrema verso l'autorità: o si sottomettono o si ribellano.",
            "In una squadra è più probabile che siano membri che leader, e spesso parlano per chi viene calpestato e trattato ingiustamente.",
            "Mettono tutto il cuore nel fare cose per gli altri, si accontentano di com'è e non amano cambiare ambiente.",
            "Sotto pressione rendono straordinariamente bene; in condizioni ideali, invece, perdono lo spirito combattivo."
        ],
        [
            "Si muovono verso il Tipo Nove: capaci di lasciare che le cose seguano il loro corso, fidandosi di chi hanno intorno, contenti di essere leali al gruppo cui appartengono e disposti a deporre la propria rigidità e le proprie difese; più sereni, più sicuri, più generosi e molto più rilassati di prima."
        ],
        [
            "Si muovono verso il Tipo Tre: stacanovisti, iperreattivi, agiscono con avventatezza e sbadataggine, non si fermano davanti a nulla pur di raggiungere lo scopo e feriscono chi li ha feriti."
        ],
        [
            "Si afferma.", "Caloroso e caro.", "Sostiene che tutti sono uguali e non opprime nessuno.",
            "Ha fiducia in sé e negli altri.", "Agisce con decisione.",
            "Agisce con lealtà ed è degno di fiducia."
        ],
        [
            "Remissivo, evasivo.", "Teme di decidere.", "Si attacca all'autorità.", "Irresoluto.",
            "Testardo e ribelle: annuisce in superficie mentre critica gli altri alle spalle."
        ],
        [
            "Estremamente insicuro.", "Con forte complesso di inferiorità.",
            "Ingigantisce i problemi.", "Estremamente ansioso e inquieto.", "Masochista."
        ],
    ]

    private static let secIt7: [[String]] = [
        [
            "L'infanzia dell'Entusiasta è piena di bei ricordi: un album di fotografie felici. Di regola nei suoi ricordi non c'è dolore.",
            "Anche quando intorno a lui accadde qualcosa di brutto, come la separazione dei genitori, raramente ciò lasciò nell'Entusiasta odio o lamentela."
        ],
        [
            "Anche quando intorno a loro accade qualcosa di brutto non producono sentimento negativo, perché la loro attenzione si sposta da sé verso il ricordo positivo.",
            "Sono sempre pieni di energia e lavoreranno sodo su ciò che li interessa. Amano avere molte opzioni insieme, con la conseguenza di non potersi dedicare interamente a nessuna.",
            "Fanno molta fatica a impegnarsi a lungo su una cosa sola.",
            "Amano la novità e seguono la tendenza; non amano sopportare pressione e temono il sentimento negativo."
        ],
        [
            "Si muovono verso il Tipo Cinque: contenuti, attenti nel pensiero, decidono solo dopo aver osservato e soppesato a fondo. Restituiscono all'ambiente ciò che hanno vissuto profondamente e non temono più che la loro gioia venga sottratta.",
            "Senza nulla di particolare da fare, comodi e a proprio agio, prendono il carattere del Cinque: preferiscono evitare la folla, fare silenzio, leggere comodamente a casa o andare a guardare il mare senza far niente."
        ],
        [
            "Si muovono verso il Tipo Uno: autoritari, pronti all'ira, testardi ed esigenti con le persone. Se qualche persona o cosa sembra poter risolvere la loro infelicità, ci si aggrappano e non la lasciano.",
            "Sotto pressione il Sette accende di colpo ogni difesa e assume lo spirito serio e pignolo dell'Uno, solo un po' meno rigoroso. La differenza è che l'Uno è serio per fare meglio e fare bene; il Sette lo è per giocare."
        ],
        [
            "Di molti talenti.", "Di ingegno rapido.", "Impara facilmente cose nuove.",
            "Risolve facilmente i problemi.", "Estroverso, filosofico, riconoscente.",
            "Molto spontaneo.", "Pieno di slancio e calore.", "Pieno di energia, con vitalità alta."
        ],
        [
            "In balia dell'appetito.", "Giocoso e senza freni.", "Mangiare, bere e divertirsi.",
            "Fare più cose insieme.",
            "Superficiale: dà l'impressione di sapere poco e di far finta di sapere molto.",
            "Iperattivo."
        ],
        [
            "Attacca e insulta gli altri.", "Perdita estrema di controllo.",
            "Avido di piacere e di ostentazione.",
            "Porta tutto al limite senza trattenere nulla, ama la ribalta e si mette in mostra.",
            "Agisce d'impulso, esagera e perde il senso del pratico."
        ],
    ]

    private static let secIt8: [[String]] = [
        [
            "Fin da bambini fu loro inculcato che il forte è rispettato e il debole è respinto, e che dovevano affidarsi a una corazza dura per sopravvivere.",
            "Eppure il loro mondo fu sempre governato da persone più alte e più forti di loro, persone che cercavano di controllare la loro vita.",
            "Per proteggersi si proposero di diventare il forte o il capo, sperando di dominare la situazione con la propria capacità."
        ],
        [
            "Si presentano come il forte o il capo, volendo controllare gli altri concorrenti potenti e disposti a qualsiasi forma di scontro pur di sconfiggere l'avversario.",
            "Impongono richieste severe per controllare chi può incidere sulla loro vita, mentre spesso sono loro stessi a infrangerle con la propria condotta.",
            "Amano proteggere gli altri, benché il loro aiuto spesso finisca per intralciare.",
            "Quando vengono umiliati o feriti, sorgono pensieri di vendetta.",
            "Perseguono il potere, rispettano la forza reale, hanno senso di giustizia e amano fare il «fratello maggiore»."
        ],
        [
            "Si muovono verso il Tipo Due: cuore cavalleresco con un lato tenero, generoso e contento di aiutare, con ideali e aspirazioni, incline a soccorrere il mondo, capace di prendersi cura degli altri con sincerità e delicatezza, e di ammorbidire il proprio carattere e la propria impulsività con un sorriso e un cuore amorevole."
        ],
        [
            "Si muovono verso il Tipo Cinque: testardi e inflessibili, si allontanano dalle persone, calcolano sugli altri, usano il proprio ragionamento per costringere gli altri e talvolta fanno gli esperti.",
            "Cominciano a immaginare cose — che i nemici possano allearsi contro di loro — e si sentono insicuri, così chi non temeva nulla finisce per temere tutti."
        ],
        [
            "Molto sicuro di sé.", "Prima l'azione.", "Leader per natura.",
            "Coraggioso e di gran cuore."
        ],
        [
            "Protegge solo se stesso.", "Soggettivo, individualista, non accetta consigli.",
            "Ama controllare le persone e l'ambiente.", "Si stima troppo.",
            "Teme di essere ferito e perciò spesso si finge potente e forte.",
            "Non sa affrontare la pressione, sa solo spingerla via."
        ],
        [
            "Violento, come un tiranno.", "Spietato.", "Dittatoriale.", "Smisurato.", "Distruttivo."
        ],
    ]

    private static let secIt9: [[String]] = [
        [
            "Il Pacificatore si sentì trascurato da bambino, e formò così l'abitudine a trascurare ciò di cui lui stesso ha davvero bisogno.",
            "Una cosa accomuna le loro infanzie: nessuno ascoltava la loro opinione, e scoprirono che nemmeno mostrare rabbia direttamente induceva qualcuno a prendere sul serio i loro pensieri.",
            "Visto che la propria istanza non pesava, non poterono che anestetizzarsi, disperdere le energie e lasciare che la mente li dimenticasse; per questo spesso non sanno di che cosa abbiano davvero bisogno."
        ],
        [
            "Spesso non distinguono ciò che conta da ciò che non conta.",
            "Poiché non riescono a conoscere il proprio vero bisogno, lo sostituiscono con cose non necessarie; la cosa più importante resta spesso all'ultimo momento della giornata.",
            "Occupano spesso la posizione intermedia, faticano a decidere una questione e faticano a dire di no.",
            "Reprimono l'energia del corpo e la sua rabbia, e anche quando diventa insopportabile essa esce solo per vie indirette.",
            "Miti e amichevoli, di grande sopportazione, timorosi di litigare con chiunque.",
            "In superficie assecondano l'opinione altrui, mentre dentro trattengono qualcosa."
        ],
        [
            "Si muovono verso il Tipo Tre: chiari e definiti negli obiettivi, profondamente interessati alla propria crescita e a realizzare il proprio potenziale. Non sono più compiacenti ma capaci di guidare la propria vita. Con quella consapevolezza di crescita diventano più sicuri, capaci di sostenere la propria opinione e anche più indipendenti."
        ],
        [
            "Si muovono verso il Tipo Sei: la loro condotta diventa estrema, sospettosa e troppo rimuginata, temono che si abbatta la sciagura, temono di essere incastrati e ingannati, e diventano più difensivi e passivi."
        ],
        [
            "Di cuore aperto.", "Sereno e di buon carattere.", "Composto e imperturbabile.",
            "Caro, innocente come un bambino.", "Felice.", "Paziente e disposto ad ascoltare."
        ],
        [
            "Troppo remissivo.", "Si appoggia agli altri per decidere.",
            "Pigro e incline a rimandare.",
            "Non ama decidere né dire la propria, per paura del conflitto, così alla fine molto resta non fatto: annuisce in faccia e agisce al contrario alle spalle."
        ],
        [
            "Inutile e indifeso.", "Ostinato.", "Senza direzione.", "Fermo, senza far nulla.",
            "Insensibile e ottuso."
        ],
    ]

    private static let secIt: [[[String]]] = [secIt1, secIt2, secIt3, secIt4, secIt5, secIt6, secIt7, secIt8, secIt9]


    // MARK: - 日本語

    private static let namesJa: [String] = [
        "完璧主義者",
        "献身的な支援者",
        "成果を追求する人",
        "ロマンを愛する芸術家",
        "物事を究める探究者",
        "慎重で忠実な人",
        "楽しみを追い求める人",
        "生まれながらのリーダー",
        "平和主義者",
    ]

    private static let taglinesJa: [String] = [
        "原則を大切にし、粘り強く、自分を律する",
        "寛大で感謝の心があり、人間関係が得意",
        "適応力があり、野心的で、集中力が高い",
        "内省的で、芸術的才能があり、表現豊か",
        "観察力が鋭く、知的好奇心が強く、プライバシーを大切にする",
        "勤勉で、頼りがいがあり、責任感が強い",
        "多才で楽観的、積極的に行動する",
        "力強く決断力があり、自信と威厳がある",
        "調和を大切にし、穏やかで、信頼できる",
    ]

    private static let summariesJa: [String] = [
        "理性的で、秩序を重んじるタイプです。高い基準と品質を保とうとし、常に細部に気を配り、生産性を高めたいと考えます。また、他人を励まして成長させ、より効率的になって正しいことをするよう促す傾向があります。秩序を重んじるあまり、自分にも他人にも批判的になりすぎることがあります。無駄や不注意が嫌いなため、大小を問わずあらゆることに口を出し続け、相手を落胆させるような批判をしてしまうこともあります。最も良い状態では、正しい判断と賢明な決断ができ、道徳的な模範となって、非常に責任感のある人になります。",
        "愛情深く、人間関係を扱うのが上手なタイプです。他人のニーズに敏感で、常にそれに応えようとします。他人の才能を認め、親友や導き手の役割を果たすことができ、人との付き合いが得意です。しかし、他人の頼みに対して「ノー」と言うのが難しく、もっと助けたいという思いから自分に大きなプレッシャーをかけてしまいます。人間味のない職場環境が嫌いなため、えこひいきをしたり、人間関係に時間を浪費したりすることもあります。最も良い状態では、共感力があり寛大で、チームの絆を深める手助けをします。",
        "適応力があり、野心的なタイプです。顧客の期待に沿って、より効率的に仕事を進める方法を知っています。魅力的で、人を惹きつけ、エネルギーに満ちていて、自分自身やチーム、企業に対する鋭い感覚を持っています。注目されることが好きで、成功や名声のある地位に惹かれることがよくあります。競争を楽しみ、地位や個人的な進歩への欲求からワーカホリックになりがちで、そのため、優位を保つために近道をしてしまうこともあります。最も良い状態では、真に才能豊かで尊敬される存在となり、人々の士気を高める模範と見なされることがよくあります。",
        "内省的で、芸術的才能のあるタイプです。表現豊かで、深い印象を与え、自分に没頭しがちで、気分が変わりやすい面があります。このロマンを愛する芸術家は独特の魅力を放ちます。良い言葉や独創性、作品への個人的な影響に対する基準については、決して妥協しません。創造性のない仕事が嫌いです。批判に過敏なため、気分が不安定になり、仕事にムラが出ることもあります。最も良い状態では、直感力と創造力を仕事に活かし、深みのある独特の感性で仕事をより良くし、他のあらゆるタイプを認めることができます。",
        "観察力が鋭く、議論好きなタイプです。知的好奇心が強く、革新的で、プライバシーを大切にし、少し風変わりです。物事を究める探究者はエネルギッシュな学習者であり実験者で、特に専門技術の分野でその力を発揮します。好奇心に従って細部を理解し、原理を探求することが好きです。分析力が高く、約束や人間関係を築くための時間を計画するよりも、発見そのものを愛します。不健康な状態では、傲慢になり、他人とコミュニケーションを取らなくなり、心の中で絶えず葛藤を抱えることもあります。最も良い状態では、物事を究める探究者は先見の明を持ち、まったく新しい考えを仕事にもたらすことができます。",
        "注目を集め、忠実なタイプです。人に好かれ、責任感があり、不安を抱え、疑い深い面があります。慎重で忠実な人は勤勉で頼りがいがあり、仕事をより効率的に進めるための連携を築くことができます。他人の動機や長所を見極め、職場環境に潜む問題を探すことができます。危機に直面することが嫌いで、みんなの意見が一致することを望み、未来を見通したいと考えます。チームから権限を与えられていないと、ためらいがちになり、行動を起こすのが非常に難しくなって、他人を責めるようになります。最も良い状態では、慎重で忠実な人は自信があり、独立心と勇気を持ち、チームをその根本的な価値観へと引き戻すことができます。",
        "多才で、楽観的なタイプです。積極的に行動し、幅広い才能を持ち、衝動的で、エネルギーが分散しがちです。楽しみを追い求める人は変化、多様性、刺激、革新の面で非常に優れています。表現が明確でユーモアのセンスがあり、自分の考えを他人に支持してもらうことができます。楽しみを追い求める人は常に流行を追い、新しい可能性や視点を探しています。複数の仕事を同時に進めることはできますが、続けることが苦手です。不健康な状態では、おしゃべりになり、注意力が散漫になってエネルギーが集中せず、多くの仕事が中途半端になってしまいます。最も良い状態では、楽しみを追い求める人は価値ある目標に焦点を合わせ、非常に効率よく仕事を進めます。",
        "力強く、決断力のあるタイプです。自信があり、威厳があり、頑固で、対抗的です。生まれながらのリーダーは自分が何をしたいかをよく分かっていて、それをうまくやり遂げる能力を常に持っています。難しい決断を下すことができ、重大な問題を自分への挑戦と捉えて、その困難を乗り越えます。支配的な地位を占めることを望み、仕事を任せたり、他人とリーダーシップを分かち合ったりすることが非常に難しいと感じます。他人を支え、守り、励ますことを喜びますが、不健康な状態では、自分のやり方で行動するよう他人を脅し、企業の内外に不必要な敵を作ってしまいます。最も良い状態では、生まれながらのリーダーは寛大になり、その力を使って他人の生活水準を高めます。",
        "調和を大切にし、穏やかなタイプです。受け入れる力が強く、信頼でき、自己満足しがちです。平和主義者はチームの中の肯定的な面を強調することで調和の取れたチームを作り、対立や緊張を和らげることができます。他人を支えて受け入れ、共に働くことができ、謙虚です。チーム内の対立が嫌いで、常に調和の取れた安定した関係を築こうとします。しかし、他人に合わせようとするあまり、自分の意見を主張することを避け、心の中で非常に怒りを抱えることもあります。不健康な状態では、仕事が非効率になり、頑固で、怠慢になります。最も良い状態では、違いを調整し、人々を集めて、安定しながらも活気のある環境を作ることができます。",
    ]

    private static let sectionTitlesJa: [String] = [
        "性格が形成される背景",
        "外に表れる姿",
        "安心し、人格が高まっているとき",
        "ストレス下で自己防衛しているとき",
        "健康的な特徴",
        "平均的な特徴",
        "不健康な特徴",
    ]

    private static let secJa1: [[String]] = [
        [
            "子どもの頃から、自分は完璧だとは見なされていないと感じ、愛されるに値する人間になることに注意を向けてきました。",
            "常に批判的な目で見られていると感じ、何かを正しくやったことを認められることはなく、もっとうまくやるよう求められてきました。",
            "公然と怒ったり批判したりする親がいた可能性があり、その言葉には責めや不承認ばかりで、愛情がありませんでした。",
            "人によっては、家庭の長男・長女であり、弟や妹のために責任を負い、責めを引き受けることを期待されていました。",
        ],
        [
            "自分への要求が厳しく、せっかちで緊張し、批判的で、支配的で、自分が正しいと思い込み、抑えきれないほど完璧を追求し、周囲のすべてをコントロールしようとする傾向が見られます。",
            "感情を抑え込み、感情の起伏があると間違いを犯すと考えます。独立して仕事をし、原則を重んじて責任感が強く、すべての時間を仕事で埋めます。",
            "正しいことだけを受け入れ、自分が正しい基準に合わないと考えるニーズには目を向けません。",
            "自分の基準がルールだと考え、「みんなが知っている」はずのルールだと信じています。ルールを破ってうまく逃げおおせた人を憎みます。",
        ],
        [
            "タイプ7へ向かい、堅苦しいイメージを下ろして自分を笑うことができ、創造的になり、新しいことに挑戦し、他人の意見を受け入れるようになります。",
            "リラックスしてくつろいでいるとき、タイプ1には少しタイプ7の特性が現れ、軽やかで気楽になり、すべてのルールを投げ捨てることさえできます。",
        ],
        [
            "タイプ4へ向かい、感情的で、気分が変わりやすく、憂鬱で、自分を批判し、時には自分に没頭して自己憐憫に陥り、自暴自棄になって落ち込み、無力感に満ちますが、それでも執着して最後までやり通そうとします。",
            "プレッシャーを受けると、タイプ1には少しタイプ4の要素が現れ、非常に自己中心的になって個人的な感情を強調します。これは、他人に理解されていないと感じたり、不公平なことを多く見たりするためです。",
            "さらに、タイプ1は自分への要求が高いため、自分の要求に達しないことで憂鬱になったり落ち込んだりすることもあります。この抑圧は心の中に何年も残ることがあるため、多くのタイプ1は自分をタイプ4だと思い込んでしまいます。",
        ],
        [
            "寛容で、道理をわきまえ、客観的です。",
            "善悪がはっきりしていて、高い理想を持ち、社会の進歩のために改革しようとします。",
            "自己規律が高く、その日にやると決めたことを翌日に延ばすことは決してありません。",
            "判断力が高いです。",
            "道徳的基準が非常に高いです。",
        ],
        [
            "理想主義的で、厳密な論理を持ち、完璧主義者です。",
            "間違いを犯すことを恐れます。",
            "他人を批判するのが好きです。",
            "他人を厳しくコントロールしたり変えようとしたりしがちです。",
            "物事を白か黒かで判断し、中間の領域がありません。",
        ],
        [
            "不寛容で、妄想的で、罰を与えようとします。",
            "自分が正しく、他人が間違っていると常に思っています。",
            "あら探しをするのが好きです。",
            "偽善者で、口では道徳を語りながら、裏では人には見せられないことをします。",
            "心が狭いです。",
        ],
    ]

    private static let secJa2: [[String]] = [
        [
            "ほとんどの献身的な支援者は、子どもの頃に他人の願いを満たすことで愛情と安心感を得てきたため、生き延びるためには他人の承認を得なければならないと幼い頃から信じています。",
            "人間関係を生き延びるための最も重要な条件と見なすため、他人の支持と承認を懸命に求め、反対を避けようとします。",
            "また、無意識のうちに自分を変えて他人に合わせることがよくあります。どう振る舞えば歓迎され、他人の愛情を得られるかを知っています。",
        ],
        [
            "他人の支持を求め、反対を避けます。自分を変えて他人に合わせようと努力します。",
            "自分は重要だと考え、その重要性や他人のニーズを満たすことを誇りに思います。",
            "グループの中では強い立場の人と付き合うことを好み、強い権力の保護を得て、グループの中で安定した地位を持ちたいと望みます。",
            "他人を満足させるために演じる複数の役割に戸惑います。「友達ごとに私への見方が違う」「本当の私はいったいどれだろう？」",
            "「成功した男性」や「優れた女性」に非常に執着します。しかし、長く付き合ううちに、本来の自分に戻ります。温和で友好的、穏やかで、遠回しな表現を好み、人を助けることが好きです。",
        ],
        [
            "タイプ4へ向かい、自分の願いを最後まで貫き通します。",
        ],
        [
            "タイプ8へ向かい、横暴で、傲慢で、わがままになり、自分の考えを他人に押し付けます。",
        ],
        [
            "公平で私心がなく、感情を注ぎ、寛大です。",
            "他人を思いやり、相手の立場に立って考え、その境遇に同情できます。",
            "人に温かく、親しみやすく、みんなに好かれる人です。",
            "マザー・テレサのように熱心に人を助けます。",
        ],
        [
            "お世辞を言い、独占的で、自己犠牲的です。",
            "必要とされることを渇望し、しばしば過度に熱心になります。",
            "独占欲が強く、相手を完全に自分のものにしたいと強く望みます。",
            "嫉妬心が強く、パートナーが異性を見ているだけでも不機嫌になります。",
            "自分は欠かせない存在だと感じ、見返りを渇望します。尽くした後は、他人からの見返りを期待します。",
        ],
        [
            "操縦し、強制し、犠牲になっていると感じます。",
            "不満ばかり言い、自分のしたことが他人に認められないために愚痴をこぼしたり批判したりします。横暴で、傲慢で、わがままになり、自分の考えを他人に押し付けます。",
        ],
    ]

    private static let secJa3: [[String]] = [
        [
            "子どもの頃から、勝者だけが他人の愛に値すると考え、幼い頃から自分の感情を忘れて、優れた成果によって必要な愛を得ようと一心に努力してきました。",
            "努力して働く目的は、承認を得て、優れた存在となり、競争に勝つことです。",
        ],
        [
            "自信があり、野心的で、行動が素早く、熱意に満ちています。成果が優れていて、常に自分の力ですべてを手に入れます。",
            "あらゆる階層のイメージを生き生きと演じることができ、仕事でも成功者の姿を見せることがよくあります。",
            "競争を受け入れることを厭わず、勝利を渇望し、他人の目に映る自分のイメージを非常に重視します。仕事がどんなに退屈でも、成果のある仕事が最も好きな活動です。自分の本当の感情には目を向けないため、空虚さを感じます。",
            "個人の価値はその人自身ではなく、行ったことにあると固く信じ、他人が認めるのは仕事の成果であって自分自身ではないと考えます。楽観的な性格を持ち、失敗に影響されることは決してありません。",
        ],
        [
            "タイプ6へ向かい、他人に自分を捧げ、その行為によって自分の価値がさらに高まったと確信します。",
            "成功したチームリーダーとなり、教養と実力があり、魅力にあふれて忠実で、適切に戦略を使い、急ぎすぎることがありません。得がたい管理の専門家であり、チームリーダーです。",
        ],
        [
            "タイプ9へ向かい、敵対的な感情から切り離され、その結果、自分は何者でもないと感じ、「真っ白」になって人格が解体し、心の中の空虚さが露わになります。",
        ],
        [
            "内なる導きがあり、適応力と野心があります。",
            "自信があります。",
            "エネルギッシュで、活力が高いです。",
            "賢明です。",
            "魅力が強く、生き生きとしています。",
            "成果が優れています。",
            "共感力があり、人と良い関係を築けます。",
            "成功したリーダーです。",
        ],
        [
            "競争的で、イメージを投影し、軽蔑的な態度を見せます。",
            "負けず嫌いが強く、常に他人を超えようとします。",
            "見せ方を重視しますが、包装に時間をかけすぎて、内面の細部を疎かにします。",
            "自分は人並み以上だと思い込み、自分を自慢するのが好きで、大げさに語ります。",
            "策略に長けています。タイプ3は勝利のためなら何でもし、自尊心を捨ててでも自分を成功させようとするからです。",
        ],
        [
            "機会主義的で、言っていることと心が一致せず、復讐心があります。",
            "他人を利用するのが好きで、他人は単なる道具だと感じがちです。人に肩を貸して登らせることも、人の肩を踏んで登ることも厭いません。",
            "人と人の間には利用しかないと考え、嫉妬心が強く、常に他人に勝ちたいと思います。",
            "自分のイメージを守るためにあらゆる方法や手段を使います。部下が良い仕事をすれば手柄を横取りし、部下を解雇することさえあります。不健康なタイプ3は他人を裏切りやすく、成果だけを求めて、道徳や感情は脇に置きます。",
        ],
    ]

    private static let secJa4: [[String]] = [
        [
            "多くの場合、見捨てられたような経験があり、いつもどこか憂鬱さを抱えています。中心にあるのは「何かが欠けている」という感覚と、揺らぎやすい自尊心です。",
            "成長過程で、置いていかれたような経験をしていることがよくあります。両親の離婚で長く父や母の愛情を失ったり、どちらか一方が現れては消えたりして、そのことで悲しみを抱えてきたのです。",
            "大人になっても、その欠落感は消えません。何かを失ったような気持ちのまま、いつも憂鬱さを帯びています。"
        ],
        [
            "感情はいつも両極端に振れがちで、深く落ち込むか、ひどく高ぶるかのどちらかです。自分の感情を大げさに捉えて本当の気持ちを見失いやすく、繊細で気持ちも揺れやすいのです。",
            "よく自分が傷つけられたと感じ、無力な様子を見せながらも、人の助けは拒んでしまいます。手に入れたものには欠点ばかりが見え、手の届かないものには良さばかりが見える。その移り変わりが、見捨てられた感覚と欠落感をさらに強めます。",
            "人が困っていたり苦しんでいたりするときは、自分の悩みを脇に置いて、全力で支えようとします。",
            "困難に直面すると気持ちが沈み、時には間違った行動に出てしまうこともあります。"
        ],
        [
            "タイプ1の方向へ進むと、落ち着いてより理性的になり、原則を持って客観的に物事に取り組めるようになります。移ろいやすい感情に振り回されることもなくなります。"
        ],
        [
            "タイプ2の方向へ進むと、恋愛では意地を通して執着し、わがままに、独占欲も強くなります。失意や抑うつに沈み、行動も不安定になりがちです。"
        ],
        [
            "自分をよく見つめ、個性が強く、繊細で、思いやりにあふれています。", "創造力が高く、想像力も豊かです。", "人の気持ちを敏感に察知します。", "感情が真摯で、自分の気持ちに正直です。", "自分らしく表現できます。"
        ],
        [
            "空想にふけり、自分を意識しすぎて、周囲から浮いてしまいがちです。", "自分を疑いやすいのです。", "感情がもろく、傷つきやすいのです。",
            "タイプ4は自我が強すぎるため、子どもの頃から周囲に認められず、わがままだ、規律がないなどと批判されることがよくあります。否定されることに慣れて自己評価が低く、自分を信じられない一方で、人には理解されていないと感じます。そうして溜まった怒りが爆発すると、手がつけられなくなります。",
            "そのためタイプ4は感情的になりがちです。タイプ4の子どもはよく泣き、自分が悪いと感じると隅に隠れて、その引きこもり方で大人の注意を引こうとします。小さい頃から弱さを見せる癖がつくと、大人になっても自己憐憫に浸り、自分を甘やかしてしまいます。"
        ],
        [
            "自分を抑えつけ、自分を苦しめてしまいます。", "ひどく落ち込み、気分が最悪になります。", "自分を責めて劣等感にさいなまれ、役立たずだと嘆き、絶望するほど自分を憎んで、生きる価値がないと感じてしまいます。"
        ],
    ]

    private static let secJa5: [[String]] = [
        [
            "思考タイプの心は、守りの固い城のようです。城主はめったに外へ出ず、いつも高い壁の後ろに隠れて外の人々を眺めています。", "自分は侵されやすいと感じていて、城壁にひびが入り、秘密を盗まれたように思っています。",
            "その防衛策は退くことです。人との接触をできるだけ減らし、自分の私的な空間をできる限り守ろうとします。"
        ],
        [
            "プライバシーを強く必要とし、内向的で自足していて、できるだけ関わりを持たないようにします。脅かされたと感じたときの最初の防衛は、退くことです。",
            "感情を表に出さず、自己コントロールを過度に重んじます。人前では気持ちを抑え、一人になったときにようやく感情を表します。", "観察するのが好きで、冷静に考えますが、物静かで内向的です。",
            "これから起こることを予測できればと望んでいます。", "博識で学があり、物事を筋道立てて考え、表現は控えめです。"
        ],
        [
            "タイプ8の方向へ進むと、大将のような風格を持ち、勇敢に挑戦して構想を実践に移せます。自分の目標達成に意欲的で、勇気と知恵を兼ね備え、人を受け入れて気遣うこともできる、得がたい将相の器となります。"
        ],
        [
            "タイプ7の方向へ進むと、非現実的になって孤高を気取り、言葉ばかりが大きくなります。白昼夢にふけって少し神経質になり、理屈ばかりを並べて優柔不断に、約束を避けながら、滔々と専門家のふりをします。"
        ],
        [
            "観察力が鋭いのです。", "分析力に優れています。", "好奇心が強いのです。", "賢く機敏で、科学者や学者、博士にふさわしい人材です。"
        ],
        [
            "感情から距離を置いてしまいます。", "聞かれても、ほとんど答えません。", "何事も傍観者として分析するばかりで、没頭できません。", "冷ややかな皮肉を言いがちです。", "何事も自分の考えに従うばかりで、人の気持ちに配慮することはめったにありません。",
            "感情の関わりを拒みます。普通の会話は問題ありませんが、感情に触れると避けてしまいます。"
        ],
        [
            "逃げて人々から離れ、深山に隠棲したように姿を見せなくなります。", "敵意に満ちて世界を憎み、人類全体が邪悪で厄介だとさえ感じます。", "現実から切り離され、多くのことがなぜ起こるのか分からなくなります。", "精神が極度に張り詰めます。"
        ],
    ]

    private static let secJa6: [[String]] = [
        [
            "幼い頃に自分を守れなかったため疑い深くなり、人の動機、特に権威ある人の動機をよく疑います。", "権威への信頼を失っていることが多く、忠誠タイプのほとんどは、信頼できない権威ある人に育てられたと語ります。",
            "共通する成長背景があります。自分を守れないと感じる子どもで、安全に隠れられる場所がなかったのです。親が子どもを罰したり辱めたりすることが、こうした信頼の欠如の主な原因で、特に親の態度が一貫しない場合はなおさらです。家庭に口外できない秘密があり、皆が黙っていなければならなかったと語る忠誠タイプもいます。",
            "幼い忠誠タイプは親の態度を予測することを覚えなければなりませんでした。大人たちが、はっきりした前触れもなく突然子どもに激怒する恐れがあったからです。"
        ],
        [
            "権威に対して極端な態度を取ります。従順になるか、反抗するかのどちらかです。", "チームではリーダーになるより一員になることが多く、踏みにじられたり不公平な扱いを受けたりする人々のために、よく声を上げます。",
            "人のために心を尽くして働き、現状に安んじて、新しい環境への変化を好みません。", "プレッシャーの前では並外れて力を発揮しますが、理想的な条件の下ではかえって意欲を失います。"
        ],
        [
            "タイプ9の方向へ進むと、自然に任せられるようになり、身近な人を信頼して、所属する集団に喜んで尽くします。堅い態度や防衛を手放せるようになり、これまでより穏やかで安心感があり、寛大で、くつろいでいられます。"
        ],
        [
            "タイプ3の方向へ進むと、仕事中毒になって過敏に反応し、軽率で無謀に行動するようになります。目的のためなら手段を選ばず、自分を傷つけた人を傷つけ返そうとします。"
        ],
        [
            "自分を肯定できます。", "親切で愛らしいのです。", "誰もが平等だという考えを持ち、人をいじめたりしません。", "自分を信じ、人も信じます。", "積極的に行動します。", "忠実に行動し、信頼に値します。"
        ],
        [
            "従順で、逃げてしまいます。", "決断を恐れます。", "権威にすがってしまいます。", "優柔不断です。", "頑固で反抗的で、表向きは同調しながら、裏では人の欠点を批判します。"
        ],
        [
            "極度に安心感が欠けています。", "劣等感が強いのです。", "問題を大げさに捉えがちです。", "極度に不安で落ち着きません。", "自虐的になってしまいます。"
        ],
    ]

    private static let secJa7: [[String]] = [
        [
            "楽しみを追うタイプの子ども時代は、楽しい思い出に満ちています。その記憶は、笑顔の写真でいっぱいのアルバムのようで、たいてい苦い思い出は含まれていません。",
            "両親の離婚のようなつらい出来事が身近にあっても、恨んだり不平を言ったりする気持ちはほとんど生まれません。"
        ],
        [
            "周囲でつらいことが起きても、否定的な感情に引きずられにくいタイプです。意識は自然と、明るい思い出のほうへ向かいます。",
            "いつもエネルギーにあふれ、興味を持てば努力を惜しみません。同時にたくさんの選択肢を持ちたがるため、一つのことに完全には打ち込めないこともあります。",
            "一つのことに対して、長く約束を守り続けるのが苦手です。",
            "新鮮さが好きで、流行にも敏感です。プレッシャーを受けることや、否定的な感情と向き合うことを避けたがります。"
        ],
        [
            "タイプ5の方向へ向かうと、自分を抑えることを覚え、物事を深く考え、よく観察し、十分に検討してから決めるようになります。自分の深い体験を周囲に還元できるようになり、楽しみを奪われることへの恐れもなくなります。",
            "特に用事がなく、ゆったり過ごせるときにはタイプ5らしい面が出ます。人混みを避けて静かに過ごし、家でくつろいで本を読んだり、海を眺めたり、何もしない時間を楽しんだりします。"
        ],
        [
            "タイプ1の方向へ向かうと、支配的で怒りっぽくなり、頑固で、人に多くを求めるようになります。自分の不満を解消してくれそうな人や物事があると、それにしがみついて離れようとしません。",
            "タイプ7がストレスを受けると、すぐにすべての防御システムが働きます。タイプ1のような真剣さと批判的な目を持ちますが、厳密さはやや欠けます。タイプ1がより良く、正しく行うために真剣になるのに対し、タイプ7が真剣になるのは遊ぶためです。"
        ],
        [
            "多才です。", "頭の回転が速いです。", "新しいことをすぐに身につけます。", "問題解決が得意です。",
            "外向的で、物事を前向きにとらえ、感謝の気持ちを忘れません。", "自発性が高いです。", "やる気にあふれ、熱心です。", "精力旺盛で、エネルギーに満ちています。"
        ],
        [
            "欲望に溺れがちです。", "遊び好きで、節度を失いがちです。", "食べること、飲むこと、遊ぶことに夢中になります。",
            "同時にいくつものことに手を出します。", "表面的で、少ししか知らないのに詳しいふりをしているように見えます。", "活動的すぎます。"
        ],
        [
            "人を攻撃したり、罵ったりします。", "極端に自制がきかなくなります。", "贅沢な楽しみや見栄えの良さを求めます。",
            "何事も極端までやり切り、余地を残しません。目立ちたがりで、自分を誇示します。", "衝動的で大げさな行動を取り、現実離れしています。"
        ],
    ]

    private static let secJa8: [[String]] = [
        [
            "子ども時代に、強い者は尊敬され、弱い者は拒まれるのだと教え込まれました。生き抜くには、強硬な外見に頼るしかないと感じていたのです。",
            "それでも、自分の世界はいつも、より大きく、より強い人たちに支配され、その人たちは自分の生活をコントロールしようとしていました。",
            "自分を守るため、強者やリーダーになろうと努め、自分の力で状況をコントロールできるようになりたいと願います。"
        ],
        [
            "強者やリーダーとして振る舞い、他の手強い競争相手をコントロールしようとします。相手を打ち負かすためなら、どんな形の対抗もいといません。",
            "自分の生活に影響を与えそうな人たちには厳しいルールを課してコントロールしようとしますが、自分自身はそのルールを破る行動を取ることがよくあります。",
            "人を守るのが好きですが、かえって迷惑をかけてしまうことも少なくありません。",
            "屈辱を受けたり傷つけられたりすると、復讐心が芽生えます。",
            "権力を求め、実力を重んじ、正義感が強く、「兄貴分」のような存在でいることを好みます。"
        ],
        [
            "タイプ2の方向へ向かうと、強さの中に優しさが宿ります。寛大で人を助けることを喜び、理想と抱負を持ち、世の中の役に立ちたいと願います。誠実に、思いやりを持って人に接し、笑顔と愛情によって、短気で衝動的な心を和らげることができるようになります。"
        ],
        [
            "タイプ5の方向へ向かうと、頑固で意地っ張りになり、人混みから離れます。人に対して打算的になり、自分の理屈で相手を従わせようとし、ときには専門家のふりをします。",
            "敵同士が手を組んで自分に対抗するのではないかと妄想し始め、安全ではないと感じるようになります。何も恐れなかったはずが、やがて誰をも恐れるようになってしまいます。"
        ],
        [
            "自信が強いです。", "行動を何より重視します。", "生まれながらのリーダーです。", "勇敢で寛大です。"
        ],
        [
            "自分を守ることしか考えません。", "主観的で個人主義的であり、人の意見を受け入れません。", "人や環境をコントロールしたがります。",
            "自分を過大評価します。", "傷つくことを恐れ、権力や力を持った人物のふりをすることがよくあります。",
            "プレッシャーに直面すると向き合う方法が分からず、ただ押しのけようとします。"
        ],
        [
            "暴力的で、暴君のようになります。", "冷酷です。", "独裁的です。", "過度に大げさです。", "破壊的です。"
        ],
    ]

    private static let secJa9: [[String]] = [
        [
            "調和を大切にするタイプは、子どもの頃に自分が軽んじられていたと感じ、そのため自分の本当のニーズを無視する癖がついています。",
            "子ども時代に共通しているのは、誰も自分の意見に耳を傾けてくれなかったことです。怒りを直接表しても、自分の考えが大切にされることはないと気づいていました。",
            "自分の権利が大切にされないと知ると、自分を麻痺させ、注意をそらし、心が自分自身を忘れてしまうようにするしかありませんでした。そのため、本当に自分が何を必要としているのか分からなくなることがよくあります。"
        ],
        [
            "何が大切で何が大切でないのか、区別がつかなくなることがよくあります。",
            "自分の本当のニーズが分からないため、不要なものでそれを代用してしまいます。最も大切なことは、一日の最後まで後回しにされがちです。",
            "いつも中間の立場にいて、物事を決めるのが難しく、「ノー」と言うのも苦手です。",
            "体のエネルギーや怒りを抑え込み、耐えられなくなっても、間接的な形でしか爆発させません。",
            "穏やかで親しみやすく、我慢強く、人と争うことを恐れます。",
            "表向きは人の意見に従いますが、本心では納得していない部分を残しています。"
        ],
        [
            "タイプ3の方向へ向かうと、明確な目標を持つようになり、自己成長や自分の可能性を発揮することに強い関心を抱きます。現状に満足するのではなく、自分の生活をコントロールできるようになります。成長への意識とともに自信がつき、自分の意見を貫けるようになり、より独立していきます。"
        ],
        [
            "タイプ6の方向へ向かうと、行動が極端になり、疑い深く心配しすぎるようになります。大きな災いが降りかかることや、人に陥れられたり騙されたりすることを恐れ、より守りに入って受け身になります。"
        ],
        [
            "心が開かれています。", "穏やかで平和です。", "落ち着いて、泰然としています。",
            "愛らしく、子どものように純真です。", "楽しげで、喜びにあふれています。", "忍耐強く、人の話に耳を傾けます。"
        ],
        [
            "従順すぎます。", "決断を人に頼ります。", "怠けて先延ばしにします。",
            "人との衝突を恐れるため、決断したり自分の意見を言ったりするのが苦手です。結局多くのことをやらずに終わり、表向きは従っても内心では従いません。"
        ],
        [
            "自分を役立たずで無力だと感じます。", "頑固です。", "方向性がありません。", "停滞して、何もしないままになります。", "無感覚で、無関心になります。"
        ],
    ]


    private static let secJa: [[[String]]] = [secJa1, secJa2, secJa3, secJa4, secJa5, secJa6, secJa7, secJa8, secJa9]
}
