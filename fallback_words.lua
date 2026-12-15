-- Compact built-in starter word lists used ONLY when no StarDict dictionaries
-- are installed in KOReader for the selected game language.

local FallbackWords = {}

FallbackWords.LISTS = {
    en = {
        -- Pangram cluster 1: A, E, G, L, N, R, T (center: A or E or T)
        "TRIANGLE", "INTEGRAL", "RELATING", "ALERTING", "ALTERING", "GENITAL", "GRANITE",
        "ENTRAIL", "RETAIL", "TANGLE", "GENTLE", "RENTAL", "ANTLER", "LINEAR", "RATTLING",
        "TALLER", "LATTER", "LETTER", "TARGET", "GARNET", "CREATE", "LATENT", "TALENT",
        "ALTER", "ALERT", "LATER", "ANGEL", "ANGLE", "ANGER", "RANGE", "LARGE", "EAGLE",
        "GLEAN", "LEARN", "RENAL", "TRAIL", "TRIAL", "TRAIN", "GRAIN", "GRANT", "GREAT",
        "GRATE", "TREAT", "TREAD", "TEAR", "RATE", "LATE", "TALE", "TALL", "TELL", "TILE",
        "TIRE", "TREE", "NEAR", "NEAT", "EARN", "REAL", "REEL", "LEAN", "LANE", "LINE",
        "LINT", "GATE", "GEAR", "GALE", "GLEN", "GRIN", "GRIT", "GNAT", "RING", "RANG",
        "RANT", "RAIN", "RAIL", "TAIL", "TILL", "TINT", "TIRE", "TEEN", "TENT", "EARL",
        -- Pangram cluster 2: C, E, I, N, O, R, T
        "REACTION", "CREATION", "NOTICER", "CRITIC", "NOTICE", "ORIENT", "RECENT", "CENTER",
        "CORNER", "CREATE", "CREDIT", "DIRECT", "ENTIRE", "INSECT", "NICER", "TRICE",
        "TONIC", "ACTOR", "CRONE", "CRIER", "RECTO", "TRACE", "CRATE", "CATER", "REACT",
        "HEART", "COIN", "CORE", "CONE", "CORN", "CITE", "NICE", "RICE", "TIRE", "TONE",
        "TORN", "TORE", "NOTE", "NOIR", "INTO", "IRON", "ICON", "RIOT", "ROOT", "RENT",
        "REST", "TEEN", "TENT", "TIER", "TINY", "TREE", "TRUE",
    },
    tr = {
        -- Pangram cluster 1: A, E, K, L, M, R, T
        "KALEMTRAŞ", "MATERYAL", "KARAMEL", "KELAM", "KALEM", "KEMAL", "KREMA", "MAKET",
        "MARAL", "MARKA", "MERAK", "METAL", "METRE", "RAKAM", "RAKET", "RAMAK", "REKLAM",
        "TAKMA", "TALER", "TAMAM", "TARAK", "TARLA", "TEKER", "TEKME", "TEMEL", "TERME",
        "ALEM", "ALET", "AMAL", "ARAK", "ARKA", "ARMA", "ARTA", "ATMA", "EKME", "ELMA",
        "EMEK", "EMEL", "ERKE", "ETEK", "ETME", "KALE", "KAMA", "KARA", "KARE", "KART",
        "KASA", "KATE", "KELE", "KEME", "KERE", "KERT", "Kral", "LAMA", "LATA", "LEKE",
        "MALA", "MALT", "MARA", "MART", "MASA", "MAYA", "MERA", "MERT", "META", "RAKM",
        "RAMA", "RATE", "TAKA", "TALA", "TANE", "TARA", "TART", "TEKE", "TELA", "TEMA",
        "TERK", "TERS", "TRAM", "AKAR", "AKMA", "ALMA", "ARMA", "ATEL", "EKEN", "ELAM",
        -- Pangram cluster 2: A, B, I, K, L, R, S
        "BALIKLAR", "KABARIK", "KISIRLA", "SABIRLI", "SARILIK", "AKILLI", "ARALIK", "ASKILI",
        "AYRILIK", "BAKIRI", "BALIK", "BASKI", "BIRAK", "ISLAK", "KABAK", "KABIR", "KALIR",
        "KARSI", "KASIR", "KIRBA", "KISIR", "KISRA", "LAKAB", "RAKIP", "SABIR", "SAKLI",
        "SALIK", "SARIK", "SIRIK", "AKIL", "AKIS", "ALIK", "ARIK", "ASIL", "ASKI", "ASIR",
        "Baki", "BALA", "BARI", "BASI", "BILA", "BIRA", "ISIL", "ISKA", "KABA", "KABI",
        "KALA", "KARA", "KARI", "KARS", "KASA", "KISA", "KIRA", "LAKA", "RAKI", "SAKA",
        "SALA", "SALI", "SARA", "SARI", "SIRA", "SIRK", "IRAK",
    },
    de = {
        "GARTEN", "TRAGEN", "RATEN", "ARTEN", "REGEN", "GEGEN", "ENGEL", "LANGER", "LANGE",
        "NAGEL", "LAGEN", "REGAL", "LAGER", "ALTER", "TALER", "LEGEN", "TEGEN", "GERNE",
        "ERLEN", "LERNT", "ERNTE", "RENTE", "TREUE", "NEBEL", "LEBEN", "GEBEN", "REGEL",
        "GELB", "GELD", "BERG", "BURG", "GRAB", "RATE", "TAGE", "GABE", "LAGE", "NAGE",
        "RAGE", "TALE", "ELAN", "REAL", "TEER", "LEER", "EHER", "NAHE", "GART", "HART",
    },
    fr = {
        "PARLER", "PLACER", "CARTE", "TRACE", "CRATE", "ECLAT", "CLAIRE", "REEL", "LIRE",
        "RIRE", "DIRE", "TIRE", "AIRE", "PAIRE", "FAIRE", "TAIRE", "PLAIRE", "CLAIR",
        "TABLE", "CABLE", "FABLE", "SABLE", "ARBRE", "CADRE", "PADRE", "CARRE", "TERRE",
        "VERRE", "SERRE", "PIERRE", "LIEN", "BIEN", "RIEN", "MIEN", "TIEN", "SIEN",
        "PART", "ARTI", "TRIE", "PRIE", "CRIE", "GRIE", "PARE", "RARE", "TARE", "GARE",
    },
    es = {
        "CANTAR", "CARTAS", "TRAER", "CREAR", "SALTAR", "FALTAR", "CANTOS", "SANTOS",
        "TANTOS", "CARNE", "TARDE", "PARTE", "ARTE", "CARTA", "RATA", "LATA", "PATA",
        "GATA", "MATA", "NATA", "BATA", "CASA", "MASA", "PASA", "TASA", "RASA", "COSA",
        "ROSA", "LOSA", "FOSA", "NOTA", "BOTA", "GOTA", "ROTA", "TOTA", "COTA", "SOTA",
        "LUNA", "CUNA", "TUNA", "DUNA", "RUNA", "UNA", "MANO", "SANO", "VANO", "GANO",
    },
}

return FallbackWords
