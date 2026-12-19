local VH = _G.VoidHub
local State = VH.State

local I18n = {}

I18n.Languages = {
    { code = "EN", english = "English",    native = "English" },
    { code = "PT", english = "Portuguese", native = "Português" },
    { code = "ES", english = "Spanish",    native = "Español" },
    { code = "RU", english = "Russian",    native = "Русский" },
    { code = "IT", english = "Italian",    native = "Italiano" },
    { code = "JA", english = "Japanese",   native = "日本語" },
    { code = "KO", english = "Korean",     native = "한국어" },
    { code = "ZH", english = "Chinese",    native = "中文" },
    { code = "FR", english = "French",     native = "Français" },
    { code = "DE", english = "German",     native = "Deutsch" }
}

local VALID_CODES = {}
for _, info in ipairs(I18n.Languages) do
    VALID_CODES[info.code] = info
end

local RAW_DICTIONARY = {
    -- Categories & Top Tabs
    ["Combat"]   = { PT = "Combate", ES = "Combate", RU = "Бой", IT = "Combattimento", JA = "戦闘", KO = "전투", ZH = "战斗", FR = "Combat", DE = "Kampf" },
    ["Player"]   = { PT = "Jogador", ES = "Jugador", RU = "Игрок", IT = "Giocatore", JA = "プレイヤー", KO = "플레이어", ZH = "玩家", FR = "Joueur", DE = "Spieler" },
    ["Movement"] = { PT = "Movimento", ES = "Movimiento", RU = "Движение", IT = "Movimento", JA = "移動", KO = "이동", ZH = "移动", FR = "Mouvement", DE = "Bewegung" },
    ["Render"]   = { PT = "Visual", ES = "Visual", RU = "Рендер", IT = "Grafica", JA = "描画", KO = "렌더", ZH = "视觉渲染", FR = "Rendu", DE = "Visuals" },
    ["World"]    = { PT = "Mundo", ES = "Mundo", RU = "Мир", IT = "Mondo", JA = "ワールド", KO = "월드", ZH = "世界", FR = "Monde", DE = "Welt" },
    ["Misc"]     = { PT = "Extras", ES = "Extras", RU = "Разное", IT = "Varie", JA = "その他", KO = "기타", ZH = "杂项", FR = "Divers", DE = "Sonstiges" },
    ["Modules"]  = { PT = "Módulos", ES = "Módulos", RU = "Модули", IT = "Moduli", JA = "モジュール", KO = "모듈", ZH = "模块", FR = "Modules", DE = "Module" },
    ["Settings"] = { PT = "Configurações", ES = "Ajustes", RU = "Настройки", IT = "Impostazioni", JA = "設定", KO = "설정", ZH = "设置", FR = "Paramètres", DE = "Einstellungen" },
    ["(Chat)"]   = { PT = "(Chat)", ES = "(Chat)", RU = "(Чат)", IT = "(Chat)", JA = "(チャット)", KO = "(채팅)", ZH = "(聊天)", FR = "(Chat)", DE = "(Chat)" },
    ["Binds"]    = { PT = "Teclas", ES = "Atajos", RU = "Бинды", IT = "Tasti", JA = "キー設定", KO = "단축키", ZH = "快捷键", FR = "Raccourcis", DE = "Tasten" },

    -- TopBar & Global UI
    ["Search modules..."]  = { PT = "Buscar módulos...", ES = "Buscar módulos...", RU = "Поиск модулей...", IT = "Cerca moduli...", JA = "モジュール検索...", KO = "모듈 검색...", ZH = "搜索模块...", FR = "Rechercher...", DE = "Module suchen..." },
    ["   Anims: ON"]       = { PT = "   Anims: ON", ES = "   Anims: ON", RU = "   Аним: ВКЛ", IT = "   Anim: ON", JA = "   アニメ: ON", KO = "   애니: ON", ZH = "   动画: 开", FR = "   Anims: ON", DE = "   Anims: AN" },
    ["   Anims: OFF"]      = { PT = "   Anims: OFF", ES = "   Anims: OFF", RU = "   Аним: ВЫКЛ", IT = "   Anim: OFF", JA = "   アニメ: OFF", KO = "   애니: OFF", ZH = "   动画: 关", FR = "   Anims: OFF", DE = "   Anims: AUS" },
    ["   Disable Mode: OFF"] = { PT = "   Ocultar: OFF", ES = "   Ocultar: OFF", RU = "   Скрытие: ВЫКЛ", IT = "   Nascondi: OFF", JA = "   非表示: OFF", KO = "   숨김: OFF", ZH = "   隐藏: 关", FR = "   Masquer: OFF", DE = "   Ausblenden: AUS" },
    ["   Hide Mode: ON"]   = { PT = "   Ocultar: ON", ES = "   Ocultar: ON", RU = "   Скрытие: ВКЛ", IT = "   Nascondi: ON", JA = "   非表示: ON", KO = "   숨김: ON", ZH = "   隐藏: 开", FR = "   Masquer: ON", DE = "   Ausblenden: AN" },
    ["   Destroy"]         = { PT = "   Fechar UI", ES = "   Cerrar UI", RU = "   Закрыть", IT = "   Chiudi", JA = "   終了", KO = "   종료", ZH = "   销毁", FR = "   Fermer", DE = "   Beenden" },
    ["UI Animations: Enabled"]  = { PT = "Animações: Ativadas", ES = "Animaciones: Activadas", RU = "Анимации: Вкл", IT = "Animazioni: Attive", JA = "アニメーション: 有効", KO = "애니메이션: 켜짐", ZH = "动画已启用", FR = "Animations: Activées", DE = "Animationen: An" },
    ["UI Animations: Disabled"] = { PT = "Animações: Desativadas", ES = "Animaciones: Desactivadas", RU = "Анимации: Выкл", IT = "Animazioni: Spente", JA = "アニメーション: 無効", KO = "애니메이션: 꺼짐", ZH = "动画已禁用", FR = "Animations: Désactivées", DE = "Animationen: Aus" },
    ["Hide Mode Disabled"] = { PT = "Modo Ocultar desativado", ES = "Modo Ocultar desactivado", RU = "Режим скрытия выкл", IT = "Modalità nascondi spenta", JA = "非表示モード無効", KO = "숨김 모드 끔", ZH = "隐藏模式已关", FR = "Masquage désactivé", DE = "Ausblenden aus" },

    -- Startup Modals: Language, EULA, Style Chooser
    ["NexOs v1.0  •  Select Language"] = {
        PT = "NexOs v1.0  •  Escolher Idioma", ES = "NexOs v1.0  •  Elegir Idioma", RU = "NexOs v1.0  •  Выбор языка",
        IT = "NexOs v1.0  •  Seleziona Lingua", JA = "NexOs v1.0  •  言語を選択", KO = "NexOs v1.0  •  언어 선택",
        ZH = "NexOs v1.0  •  选择语言", FR = "NexOs v1.0  •  Langue", DE = "NexOs v1.0  •  Sprache"
    },
    ["Choose your interface language (changeable anytime in Quick Guide or Settings):"] = {
        PT = "Escolha o idioma da interface (altere quando quiser no Guia ou em Configurações):",
        ES = "Elige el idioma de la interfaz (puedes cambiarlo cuando quieras en la Guía o Ajustes):",
        RU = "Выберите язык интерфейса (можно изменить в Гиде или Настройках):",
        IT = "Scegli la lingua dell'interfaccia (modificabile nella Guida o Impostazioni):",
        JA = "UI言語を選択してください（ガイドや設定でいつでも変更可能）:",
        KO = "UI 언어를 선택하세요 (가이드 또는 설정에서 언제든 변경 가능):",
        ZH = "选择界面语言（随时可在指南或设置中更改）：",
        FR = "Choisissez la langue de l'interface (modifiable dans le Guide ou Paramètres) :",
        DE = "Wähle die Sprache (jederzeit im Guide oder in Einstellungen änderbar):"
    },
    ["⚠ Translations are EXPERIMENTAL — some labels may stay in English or sound imprecise."] = {
        PT = "⚠ As traduções são EXPERIMENTAIS — alguns termos podem soar imprecisos ou ficar em inglês.",
        ES = "⚠ Las traducciones son EXPERIMENTALES — algunos términos pueden variar o seguir en inglés.",
        RU = "⚠ Переводы ЭКСПЕРИМЕНТАЛЬНЫЕ — некоторые термины могут оставаться на английском.",
        IT = "⚠ Le traduzioni sono SPERIMENTALI — alcuni termini potrebbero risultare imprecisi.",
        JA = "⚠ 翻訳は実験的機能（EXPERIMENTAL）です — 一部英語のままや不自然な表現が残る場合があります。",
        KO = "⚠ 번역은 실험적(EXPERIMENTAL) 기능입니다 — 일부 표현이 부자연스럽거나 영어로 남을 수 있습니다.",
        ZH = "⚠ 翻译为实验性功能（EXPERIMENTAL）— 部分文本可能仍为英文或不够准确。",
        FR = "⚠ Les traductions sont EXPÉRIMENTALES — certains libellés peuvent être approximatifs.",
        DE = "⚠ Übersetzungen sind EXPERIMENTELL — einige Begriffe können ungenau oder Englisch sein."
    },
    ["Translations Status"] = {
        PT = "Status das Traduções", ES = "Estado de Traducciones", RU = "Статус перевода", IT = "Stato Traduzioni", JA = "翻訳ステータス", KO = "번역 상태", ZH = "翻译状态", FR = "Statut Traductions", DE = "Übersetzungsstatus"
    },
    ["EXPERIMENTAL"] = {
        PT = "EXPERIMENTAL", ES = "EXPERIMENTAL", RU = "ЭКСПЕРИМЕНТ", IT = "SPERIMENTALE", JA = "実験的", KO = "실험적", ZH = "实验性", FR = "EXPÉRIMENTAL", DE = "EXPERIMENTELL"
    },
    ["Interface Language (Experimental)"] = {
        PT = "Idioma da UI (Experimental)", ES = "Idioma de UI (Experimental)", RU = "Язык (Эксперимент)", IT = "Lingua UI (Sperimentale)", JA = "UI言語 (実験的)", KO = "UI 언어 (실험적)", ZH = "界面语言 (实验性)", FR = "Langue UI (Expérimental)", DE = "UI-Sprache (Experimentell)"
    },
    ["Continue  >"] = { PT = "Continuar  >", ES = "Continuar  >", RU = "Далее  >", IT = "Continua  >", JA = "続ける  >", KO = "계속  >", ZH = "继续  >", FR = "Continuer  >", DE = "Weiter  >" },
    ["Interface Language"] = { PT = "Idioma da UI", ES = "Idioma de la UI", RU = "Язык интерфейса", IT = "Lingua UI", JA = "UI言語", KO = "UI 언어", ZH = "界面语言", FR = "Langue UI", DE = "UI-Sprache" },
    ["Language Selector"] = { PT = "Selecionar Idioma", ES = "Selector de Idioma", RU = "Выбор языка", IT = "Seleziona Lingua", JA = "言語選択", KO = "언어 선택", ZH = "语言选择", FR = "Langue", DE = "Sprache" },
    ["NexOs v1.0  •  Terms & Setup"] = {
        PT = "NexOs v1.0  •  Termos e Início", ES = "NexOs v1.0  •  Términos e Inicio", RU = "NexOs v1.0  •  Условия",
        IT = "NexOs v1.0  •  Termini", JA = "NexOs v1.0  •  利用規約", KO = "NexOs v1.0  •  약관 및 설정",
        ZH = "NexOs v1.0  •  条款与设置", FR = "NexOs v1.0  •  Conditions", DE = "NexOs v1.0  •  Bedingungen"
    },
    ["This script may trigger anti-cheat bans in strict games due to client modifications. Use at your own discretion — your decision is saved after continuing.\n\nBy clicking Agree, you connect to NexOs's Supabase network service for client detection, synced chat, and live remote features. If you prefer an offline build, you can fork this open-source, unobfuscated repository and remove those services."] = {
        PT = "Este script pode causar banimento em jogos com anti-cheat rigoroso. Use por sua conta e risco — sua escolha fica salva ao continuar.\n\nAo aceitar, você se conecta ao serviço Supabase do NexOs para detecção de clientes e chat sincronizado.",
        ES = "Este script puede activar bloqueos anti-cheat en juegos estrictos. Úsalo bajo tu propio riesgo — tu elección se guarda al continuar.\n\nAl aceptar, te conectas al servicio Supabase de NexOs para detección de clientes y chat sincronizado.",
        RU = "Этот скрипт может вызвать бан античита в строгих играх. Используйте на свой риск.\n\nНажимая «Принять», вы подключаетесь к сети NexOs Supabase для чата и обнаружения клиентов.",
        IT = "Questo script può causare ban anti-cheat in giochi severi. Usa a tua discrezione.\n\nAccettando, ti connetti ai servizi Supabase di NexOs per chat e rilevamento.",
        JA = "このスクリプトは厳しいアンチチートで制限される場合があります。自己責任でご使用ください。\n\n同意すると同期チャット等のNexOs Supabaseサービスに接続します。",
        KO = "이 스크립트는 엄격한 게임에서 제재를 유발할 수 있습니다. 본인 책임하에 사용하세요.\n\n동의 시 NexOs Supabase 네트워크(채팅/감지)에 연결됩니다.",
        ZH = "在反作弊严格的游戏中修改客户端可能导致封禁，请自行承担风险。\n\n点击同意即连接 NexOs 的 Supabase 服务（客户端检测与同步聊天）。",
        FR = "Ce script peut déclencher l'anti-triche dans certains jeux. Utilisez à vos risques.\n\nEn acceptant, vous vous connectez au réseau Supabase de NexOs.",
        DE = "Dieses Skript kann Anti-Cheat-Bans auslösen. Nutzung auf eigene Gefahr.\n\nMit Akzeptieren verbindest du dich mit NexOss Supabase-Dienst."
    },
    ["Agree & Continue"] = { PT = "Aceitar e Continuar", ES = "Aceptar y Continuar", RU = "Принять", IT = "Accetta e Continua", JA = "同意して続ける", KO = "동의 및 계속", ZH = "同意并继续", FR = "Accepter", DE = "Akzeptieren" },
    ["Decline & Exit"]   = { PT = "Recusar e Sair", ES = "Rechazar y Salir", RU = "Выйти", IT = "Rifiuta ed Esci", JA = "終了", KO = "거절 및 종료", ZH = "拒绝并退出", FR = "Refuser", DE = "Ablehnen" },
    ["NexOs v1.0  •  UI Style & Transparency"] = {
        PT = "NexOs v1.0  •  Estilo e Transparência", ES = "NexOs v1.0  •  Estilo y Transparencia", RU = "NexOs v1.0  •  Стиль и прозрачность",
        IT = "NexOs v1.0  •  Stile e Trasparenza", JA = "NexOs v1.0  •  スタイル設定", KO = "NexOs v1.0  •  스타일 및 투명도",
        ZH = "NexOs v1.0  •  界面风格", FR = "NexOs v1.0  •  Style UI", DE = "NexOs v1.0  •  UI-Stil"
    },
    ["Choose your preferred panel style (changeable anytime in Settings -> UI):"] = {
        PT = "Escolha o estilo dos painéis (altere quando quiser em Configurações → Aparência UI):",
        ES = "Elige el estilo de los paneles (cambiable en Ajustes → Apariencia UI):",
        RU = "Выберите стиль панелей (изменяется в Настройки → Внешний вид):",
        IT = "Scegli lo stile dei pannelli (modificabile in Impostazioni → UI):",
        JA = "パネルスタイルを選択してください（設定 → UI でいつでも変更可能）:",
        KO = "패널 스타일을 선택하세요 (설정 → UI에서 변경 가능):",
        ZH = "选择喜欢的面板风格（随时可在 设置 → 界面定制 中切换）：",
        FR = "Choisissez le style des panneaux (modifiable dans Paramètres → UI) :",
        DE = "Wähle deinen Panel-Stil (jederzeit in Einstellungen → UI änderbar):"
    },
    ["Classic Dark"]   = { PT = "Carbono Escuro", ES = "Carbono Oscuro", RU = "Тёмный карбон", IT = "Scuro Classico", JA = "クラシックダーク", KO = "클래식 다크", ZH = "经典深色", FR = "Sombre Carbone", DE = "Klassisch Dunkel" },
    ["See-Through"]    = { PT = "Vidro Translúcido", ES = "Cristal Translúcido", RU = "Прозрачное стекло", IT = "Trasparente", JA = "半透明ガラス", KO = "반투명 글래스", ZH = "半透明玻璃", FR = "Verre Translucide", DE = "Durchscheinend" },
    ["CARBON OPAQUE"]  = { PT = "CARBONO OPACO", ES = "CARBONO OPACO", RU = "ПЛОТНЫЙ КАРБОН", IT = "CARBONIO OPACO", JA = "カーボン不透明", KO = "카본 불투명", ZH = "碳纤维不透明", FR = "CARBONE OPAQUE", DE = "CARBON OPAC" },
    ["TRANSLUCENT GLASS"] = { PT = "VIDRO TRANSLÚCIDO", ES = "CRISTAL TRANSLÚCIDO", RU = "МАТОВОЕ СТЕКЛО", IT = "VETRO TRASLUCIDO", JA = "半透明ガラス", KO = "반투명 글래스", ZH = "半透明玻璃", FR = "VERRE TRANSLUCIDE", DE = "TRANSPARENT" },
    ["Crisp carbon low-poly texture with maximum readability and dark contrast."] = {
        PT = "Textura carbono nítida com leitura máxima e alto contraste.",
        ES = "Textura carbono nítida con máxima legibilidad y alto contraste.",
        RU = "Чёткий карбоновый фон с максимальной читаемостью.",
        IT = "Texture in carbonio nitida con massima leggibilità.",
        JA = "視認性に優れたカーボンテクスチャ。",
        KO = "가독성이 뛰어난 카본 텍스처.",
        ZH = "清晰碳纤维纹理，带来极佳对比度与可读性。",
        FR = "Texture carbone nette avec lisibilité maximale.",
        DE = "Klare Carbon-Textur mit optimaler Lesbarkeit."
    },
    ["Translucent glass panels showing the game behind your hub menus."] = {
        PT = "Painéis de vidro translúcido mostrando o jogo atrás dos menus.",
        ES = "Paneles translúcidos que dejan ver el juego detrás del menú.",
        RU = "Полупрозрачные панели с видом на игру.",
        IT = "Pannelli trasparenti che mostrano il gioco dietro i menu.",
        JA = "背景のゲームが透けて見える半透明パネル。",
        KO = "메뉴 뒤로 게임이 비치는 반투명 패널.",
        ZH = "半透明玻璃面板，透出背后的游戏画面。",
        FR = "Panneaux translucides laissant voir le jeu.",
        DE = "Durchscheinende Panels mit Blick aufs Spiel."
    },
    ["SELECTED"] = { PT = "ATIVO", ES = "ELEGIDO", RU = "ВЫБРАНО", IT = "SCELTO", JA = "選択中", KO = "선택됨", ZH = "已选", FR = "CHOISI", DE = "AKTIV" },
    ["Confirm Style & Continue  >"] = { PT = "Confirmar e Continuar  >", ES = "Confirmar y Continuar  >", RU = "Подтвердить  >", IT = "Conferma Stile  >", JA = "確定して続行  >", KO = "확인 및 계속  >", ZH = "确认并继续  >", FR = "Confirmer  >", DE = "Bestätigen & Weiter  >" },

    -- Panels & Headers
    ["Client Settings - NexOs v1.0"] = { PT = "Configurações - NexOs v1.0", ES = "Ajustes - NexOs v1.0", RU = "Настройки - NexOs v1.0", IT = "Impostazioni - NexOs v1.0", JA = "設定 - NexOs v1.0", KO = "설정 - NexOs v1.0", ZH = "客户端设置 - NexOs v1.0", FR = "Paramètres - NexOs v1.0", DE = "Einstellungen - NexOs v1.0" },
    ["Network Chat & Server Users"] = { PT = "Chat de Rede e Jogadores", ES = "Chat de Red y Jugadores", RU = "Сетевой чат и игроки", IT = "Chat di Rete e Utenti", JA = "ネットチャット & ユーザー", KO = "네트워크 채팅 및 유저", ZH = "网络聊天与用户", FR = "Chat Réseau & Joueurs", DE = "Netzwerk-Chat & Spieler" },
    ["Keybind Manager"] = { PT = "Gerenciador de Teclas", ES = "Gestor de Atajos", RU = "Менеджер биндов", IT = "Gestore Tasti", JA = "キー設定", KO = "단축키 관리", ZH = "快捷键管理", FR = "Raccourcis Clavier", DE = "Tastenbelegung" },

    -- Settings Sidebar & Core Options
    ["Profiles"]          = { PT = "Perfis", ES = "Perfiles", RU = "Профили", IT = "Profili", JA = "プロファイル", KO = "프로필", ZH = "预设档案", FR = "Profils", DE = "Profile" },
    ["UI Customization"]  = { PT = "Aparência UI", ES = "Apariencia UI", RU = "Внешний вид", IT = "Aspetto UI", JA = "UI外観", KO = "UI 외관", ZH = "界面外观", FR = "Apparence UI", DE = "UI-Design" },
    ["HUD Settings"]      = { PT = "HUD", ES = "HUD", RU = "HUD", IT = "HUD", JA = "HUD設定", KO = "HUD 설정", ZH = "HUD 设置", FR = "HUD", DE = "HUD" },
    ["Input & Macros"]    = { PT = "Entrada e Macros", ES = "Entrada y Macros", RU = "Ввод и макросы", IT = "Input e Macro", JA = "入力 & マクロ", KO = "입력 및 매크로", ZH = "输入与宏", FR = "Entrées & Macros", DE = "Eingabe & Makros" },
    ["System & Config"]   = { PT = "Sistema e Saves", ES = "Sistema y Guardado", RU = "Система", IT = "Sistema", JA = "システム", KO = "시스템", ZH = "系统设置", FR = "Système", DE = "System" },
    ["Module Manager"]    = { PT = "Gerenciar Módulos", ES = "Gestor de Módulos", RU = "Модули", IT = "Gestore Moduli", JA = "モジュール管理", KO = "모듈 관리", ZH = "模块管理", FR = "Gestion Modules", DE = "Modul-Manager" },
    ["Save All Config"]   = { PT = "Salvar Config", ES = "Guardar Config", RU = "Сохранить всё", IT = "Salva Tutto", JA = "全て保存", KO = "모두 저장", ZH = "保存配置", FR = "Tout Sauver", DE = "Speichern" },
    ["Configuration saved!"] = { PT = "Configuração salva!", ES = "¡Configuración guardada!", RU = "Сохранено!", IT = "Salvato!", JA = "保存しました!", KO = "저장됨!", ZH = "配置已保存!", FR = "Sauvegardé !", DE = "Gespeichert!" },
    ["Quick Configuration Profiles"] = { PT = "Perfis Rápidos", ES = "Perfiles Rápidos", RU = "Быстрые профили", IT = "Profili Rapidi", JA = "クイックプロファイル", KO = "빠른 프로필", ZH = "快速预设", FR = "Profils Rapides", DE = "Schnell-Profile" },
    ["Disable All Active Modules"] = { PT = "Desativar Todos Módulos", ES = "Desactivar Todo", RU = "Откл. все модули", IT = "Disattiva Tutto", JA = "全て無効化", KO = "모든 모듈 끄기", ZH = "关闭全部模块", FR = "Tout Désactiver", DE = "Alle Module aus" },
    ["Save Current Layout & Profile"] = { PT = "Salvar Layout Atual", ES = "Guardar Diseño Actual", RU = "Сохранить макет", IT = "Salva Layout", JA = "現在の配置を保存", KO = "현재 레이아웃 저장", ZH = "保存当前布局", FR = "Sauver Disposition", DE = "Layout speichern" },
    ["Theme & Galaxy Style"] = { PT = "Tema e Estilo Galáxia", ES = "Tema y Estilo Galaxia", RU = "Тема и Галактика", IT = "Tema e Stile", JA = "テーマ設定", KO = "테마 설정", ZH = "主题风格", FR = "Thème & Style", DE = "Thema & Stil" },
    ["Active Theme"]         = { PT = "Tema Ativo", ES = "Tema Activo", RU = "Тема", IT = "Tema", JA = "テーマ", KO = "테마", ZH = "当前主题", FR = "Thème", DE = "Thema" },
    ["Gradient Style"]       = { PT = "Estilo Gradiente", ES = "Estilo Degradado", RU = "Градиент", IT = "Gradiente", JA = "グラデーション", KO = "그라디언트", ZH = "渐变样式", FR = "Dégradé", DE = "Verlauf" },
    ["UI Transparency Style"] = { PT = "Transparência UI", ES = "Transparencia UI", RU = "Прозрачность", IT = "Trasparenza UI", JA = "透過スタイル", KO = "투명도 스타일", ZH = "透明度风格", FR = "Transparence", DE = "Transparenz" },
    ["Auto-Scale UI (PC & Mobile)"] = { PT = "Auto-Escala UI", ES = "Auto-Escala UI", RU = "Авто-масштаб", IT = "Auto-Scala UI", JA = "UI自動スケール", KO = "UI 자동 배율", ZH = "UI 自动缩放", FR = "Échelle Auto", DE = "Auto-Skalierung" },
    ["Enable UI Animations"] = { PT = "Animações da UI", ES = "Animaciones UI", RU = "Анимации UI", IT = "Animazioni UI", JA = "UIアニメ", KO = "UI 애니메이션", ZH = "UI 动画", FR = "Animations UI", DE = "UI-Animationen" },
    ["Carbon Low-Poly Panel BG"] = { PT = "Fundo Carbono", ES = "Fondo Carbono", RU = "Карбоновый фон", IT = "Sfondo Carbonio", JA = "カーボン背景", KO = "카본 배경", ZH = "碳纤维背景", FR = "Fond Carbone", DE = "Carbon-Hintergrund" },
    ["Show Mobile Floating Toggle"] = { PT = "Botão Flutuante Mobile", ES = "Botón Flotante Móvil", RU = "Кнопка меню (Моб.)", IT = "Tasto Fluttuante Mobile", JA = "モバイル開閉ボタン", KO = "모바일 토글 버튼", ZH = "移动端悬浮开关", FR = "Bouton Mobile", DE = "Mobiler Schalter" },
    ["Manage Mobile Floating Binds"] = { PT = "Abrir Menu de Binds Mobile", ES = "Abrir Menú Móvil de Binds", RU = "Плавающие кнопки", IT = "Apri Menu Binds Mobile", JA = "モバイルバインド管理", KO = "모바일 바인드 열기", ZH = "管理悬浮按键", FR = "Gérer Boutons Mobiles", DE = "Mobile Buttons öffnen" },
    ["Menu Toggle Key"] = { PT = "Tecla Abrir Menu", ES = "Tecla Menú", RU = "Клавиша меню", IT = "Tasto Menu", JA = "メニューキー", KO = "메뉴 토글 키", ZH = "菜单按键", FR = "Touche Menu", DE = "Menü-Taste" },
    ["Open Experimental Tutorial Guide"] = { PT = "Abrir Guia Rápido", ES = "Abrir Guía Rápida", RU = "Открыть гид", IT = "Apri Guida", JA = "ガイドを開く", KO = "가이드 열기", ZH = "打开快速指南", FR = "Ouvrir Guide", DE = "Guide öffnen" },
    ["Restore All Hidden Modules"] = { PT = "Restaurar Todos Ocultos", ES = "Restaurar Ocultos", RU = "Вернуть скрытые", IT = "Ripristina Nascosti", JA = "非表示を全て復元", KO = "숨긴 모듈 복원", ZH = "恢复全部隐藏模块", FR = "Tout Restaurer", DE = "Alle wiederherstellen" },
    ["No modules are currently hidden."] = { PT = "Nenhum módulo oculto.", ES = "Sin módulos ocultos.", RU = "Нет скрытых модулей.", IT = "Nessun modulo nascosto.", JA = "非表示はありません。", KO = "숨겨진 모듈 없음.", ZH = "当前没有隐藏模块。", FR = "Aucun module masqué.", DE = "Keine Module versteckt." },
    ["Restore"] = { PT = "Restaurar", ES = "Restaurar", RU = "Вернуть", IT = "Ripristina", JA = "復元", KO = "복원", ZH = "恢复", FR = "Restaurer", DE = "Wiederherstellen" },

    -- Binds Toolbar
    ["Search binds..."] = { PT = "Buscar atalhos...", ES = "Buscar atajos...", RU = "Поиск биндов...", IT = "Cerca tasti...", JA = "検索...", KO = "검색...", ZH = "搜索...", FR = "Rechercher...", DE = "Suchen..." },
    ["Save Binds"] = { PT = "Salvar", ES = "Guardar", RU = "Сохранить", IT = "Salva", JA = "保存", KO = "저장", ZH = "保存", FR = "Sauver", DE = "Speichern" },
    ["Clear Mod Binds"] = { PT = "Limpar", ES = "Limpiar", RU = "Очистить", IT = "Pulisci", JA = "クリア", KO = "초기화", ZH = "清除", FR = "Effacer", DE = "Leeren" },
    ["All"]    = { PT = "Todos", ES = "Todos", RU = "Все", IT = "Tutti", JA = "全て", KO = "전체", ZH = "全部", FR = "Tous", DE = "Alle" },
    ["Bound"]  = { PT = "Definidos", ES = "Asignados", RU = "Занятые", IT = "Assegnati", JA = "設定済", KO = "지정됨", ZH = "已绑定", FR = "Liés", DE = "Belegt" },
    ["System"] = { PT = "Sistema", ES = "Sistema", RU = "Система", IT = "Sistema", JA = "システム", KO = "시스템", ZH = "系统", FR = "Système", DE = "System" },

    -- Mobile Floating Binds & Dock Tabs
    ["Home"]   = { PT = "Início", ES = "Inicio", RU = "Главная", IT = "Home", JA = "ホーム", KO = "홈", ZH = "主页", FR = "Accueil", DE = "Start" },
    ["Style"]  = { PT = "Estilo", ES = "Estilo", RU = "Стиль", IT = "Stile", JA = "スタイル", KO = "스타일", ZH = "样式", FR = "Style", DE = "Stil" },
    ["Themes"] = { PT = "Temas", ES = "Temas", RU = "Темы", IT = "Temi", JA = "テーマ", KO = "테마", ZH = "主题", FR = "Thèmes", DE = "Themen" },
    ["Hide"]   = { PT = "Ocultar", ES = "Ocultar", RU = "Скрыть", IT = "Nascondi", JA = "隠す", KO = "숨기기", ZH = "隐藏", FR = "Cacher", DE = "Ausblenden" },
    ["Mobile Floating Binds"] = { PT = "Mobile Floating Binds", ES = "Mobile Floating Binds", RU = "Mobile Floating Binds", IT = "Mobile Floating Binds", JA = "モバイル浮遊ボタン", KO = "모바일 플로팅 키", ZH = "移动端悬浮按键", FR = "Boutons Mobiles", DE = "Mobile Buttons" },
    ["Open Floating Binds Menu"] = { PT = "Abrir Menu Mobile", ES = "Abrir Menú Móvil", RU = "Открыть Моб. меню", IT = "Apri Menu Mobile", JA = "モバイルメニューを開く", KO = "모바일 메뉴 열기", ZH = "打开移动端菜单", FR = "Ouvrir Menu Mobile", DE = "Mobil-Menü öffnen" },
    ["Lock Drag Positions"]   = { PT = "Travar Botões", ES = "Bloquear Botones", RU = "Блокировать кнопки", IT = "Blocca Tasti", JA = "ボタン位置を固定", KO = "버튼 위치 잠금", ZH = "锁定位置", FR = "Verrouiller", DE = "Position sperren" },
    ["Button Shape"]          = { PT = "Formato do Botão", ES = "Forma del Botón", RU = "Форма кнопки", IT = "Forma Tasto", JA = "ボタン形状", KO = "버튼 모양", ZH = "按钮形状", FR = "Forme", DE = "Button-Form" },
    ["Bind Size Scale (%)"]   = { PT = "Tamanho (%)", ES = "Tamaño (%)", RU = "Размер (%)", IT = "Scala (%)", JA = "サイズ (%)", KO = "크기 (%)", ZH = "缩放 (%)", FR = "Taille (%)", DE = "Größe (%)" },
    ["Bind Opacity (%)"]      = { PT = "Opacidade (%)", ES = "Opacidad (%)", RU = "Прозрачность (%)", IT = "Opacità (%)", JA = "不透明度 (%)", KO = "투명도 (%)", ZH = "不透明度 (%)", FR = "Opacité (%)", DE = "Deckkraft (%)" },
    ["Reset Button Positions"] = { PT = "Resetar Posições", ES = "Reiniciar Posiciones", RU = "Сбросить позиции", IT = "Reimposta Posizioni", JA = "位置をリセット", KO = "위치 초기화", ZH = "重置位置", FR = "Réinitialiser", DE = "Zurücksetzen" },
    ["Actions"] = { PT = "Ações", ES = "Acciones", RU = "Действия", IT = "Azioni", JA = "アクション", KO = "액션", ZH = "动作", FR = "Actions", DE = "Aktionen" },
    ["Remove"] = { PT = "Remover", ES = "Quitar", RU = "Убрать", IT = "Rimuovi", JA = "削除", KO = "제거", ZH = "移除", FR = "Retirer", DE = "Entfernen" },
    ["Option Card Opacity (%)"] = { PT = "Opacidade Opções (%)", ES = "Opacidad Opciones (%)", RU = "Прозр. опций (%)", IT = "Opacità Opzioni (%)", JA = "パネル透明度 (%)", KO = "옵션 투명도 (%)", ZH = "选项透明度 (%)", FR = "Opacité Options (%)", DE = "Deckkraft (%)" },
    ["Built for Mobile (Experimental)"] = { PT = "Feito para Mobile (Experimental)", ES = "Hecho para Móvil (Experimental)", RU = "Для моб. (Эксперимент)", IT = "Per Mobile (Sperimentale)", JA = "モバイル用 (実験的)", KO = "모바일 전용 (실험적)", ZH = "移动端专用 (实验性)", FR = "Pour Mobile (Expérimental)", DE = "Für Mobil (Experimentell)" },

    ["Mobile"] = { PT = "Mobile", ES = "Móvil", RU = "Моб.", IT = "Mobile", JA = "モバイル", KO = "모바일", ZH = "移动端", FR = "Mobile", DE = "Mobil" },
    -- Essential Checkpoints & Logs UI controls (keep feature names universal)
    ["Save Checkpoint"] = { PT = "Salvar Ponto", ES = "Guardar Punto", RU = "Сохранить", IT = "Salva Punto", JA = "保存", KO = "저장", ZH = "保存", FR = "Sauver", DE = "Speichern" },
    ["Save Changes"] = { PT = "Salvar", ES = "Guardar", RU = "Сохранить", IT = "Salva", JA = "保存", KO = "저장", ZH = "保存", FR = "Enregistrer", DE = "Speichern" },
    ["Cancel"] = { PT = "Cancelar", ES = "Cancelar", RU = "Отмена", IT = "Annulla", JA = "キャンセル", KO = "취소", ZH = "取消", FR = "Annuler", DE = "Abbrechen" },
    ["Use My Position"] = { PT = "Minha Posição", ES = "Mi Posición", RU = "Моя позиция", IT = "Mia Posizione", JA = "現在座標", KO = "현재 위치", ZH = "当前坐标", FR = "Ma Position", DE = "Meine Position" },
    ["This Server"] = { PT = "Este Servidor", ES = "Este Servidor", RU = "Этот сервер", IT = "Questo Server", JA = "このサーバー", KO = "현재 서버", ZH = "当前服务器", FR = "Ce Serveur", DE = "Dieser Server" },
    ["All Sessions"] = { PT = "Todas Sessões", ES = "Todas Sesiones", RU = "Все сессии", IT = "Tutte Sessioni", JA = "全セッション", KO = "모든 세션", ZH = "全部会话", FR = "Toutes Sessions", DE = "Alle Sitzungen" },

    -- Essential Settings & System UI Controls
    ["UI Scale Multiplier (%)"] = { PT = "Escala UI (%)", ES = "Escala UI (%)", RU = "Масштаб (%)", IT = "Scala UI (%)", JA = "UIスケール (%)", KO = "UI 배율 (%)", ZH = "UI 缩放 (%)", FR = "Échelle (%)", DE = "Skalierung (%)" },
    ["Search settings"] = { PT = "Buscar configurações" },
    ["Copy notification history"] = { PT = "Copiar histórico de avisos" },
    ["Snap HUD to grid"] = { PT = "Alinhar HUD à grade" },
    ["Watermark text"] = { PT = "Texto da marca" },
    ["Export filtered log"] = { PT = "Exportar log filtrado" },
    ["Bar response"] = { PT = "Resposta das barras" },
    ["Smoothing"] = { PT = "Suavização" },
    ["No matches"] = { PT = "Nenhum resultado" },
    ["Panel Background"] = { PT = "Fundo do painel" },
    ["Hide friends too"] = { PT = "Ocultar amigos também" },
    ["Fit full avatar"] = { PT = "Enquadrar avatar inteiro" },
    ["Portrait margin (%)"] = { PT = "Margem do retrato (%)" },
    ["Refresh notification history"] = { PT = "Atualizar histórico de avisos" },
    ["HUD position"] = { PT = "Posição do HUD" },
    ["HUD left margin"] = { PT = "Margem esquerda do HUD" },
    ["ArrayList X"] = { PT = "Lista ativa X" },
    ["ArrayList Y"] = { PT = "Lista ativa Y" },
    ["Export unavailable"] = { PT = "Exportação indisponível" },
    ["History copied"] = { PT = "Histórico copiado" },
    ["Clipboard unavailable"] = { PT = "Área de transferência indisponível" },
    ["Wallpaper unavailable"] = { PT = "Imagem indisponível" },
    ["Refresh Version Data"] = { PT = "Atualizar versões" },
    ["Local textures unavailable. Choose Classic sky."] = { PT = "Texturas locais indisponíveis. Selecione Classic sky." },
    ["View mode"] = { PT = "Modo de exibição" },
    ["No entries yet"] = { PT = "Nenhuma entrada ainda" },
    ["Interface Font"] = { PT = "Fonte", ES = "Fuente", RU = "Шрифт", IT = "Font", JA = "フォント", KO = "글꼴", ZH = "字体", FR = "Police", DE = "Schriftart" },
    ["Reset Visual Theme to Galaxy"] = { PT = "Resetar para Galaxy", ES = "Restablecer a Galaxy", RU = "Сброс на Galaxy", IT = "Ripristina Galaxy", JA = "Galaxyに戻す", KO = "Galaxy로 초기화", ZH = "重置为 Galaxy", FR = "Réinitialiser Galaxy", DE = "Galaxy zurücksetzen" },
    ["Display Client Watermark"] = { PT = "Mostrar Watermark", ES = "Mostrar Watermark", RU = "Watermark", IT = "Mostra Watermark", JA = "Watermark表示", KO = "워터마크 표시", ZH = "显示 Watermark", FR = "Watermark", DE = "Watermark" },
    ["Display Player Coordinates"] = { PT = "Mostrar Coordenadas", ES = "Mostrar Coordenadas", RU = "Координаты", IT = "Coordinate", JA = "座標を表示", KO = "좌표 표시", ZH = "显示坐标", FR = "Coordonnées", DE = "Koordinaten" },
    ["Display Server Age HUD"] = { PT = "Tempo do Servidor", ES = "Edad del Servidor", RU = "Время сервера", IT = "Età Server", JA = "サーバー時間", KO = "서버 시간", ZH = "服务器时间", FR = "Âge du serveur", DE = "Server-Zeit" },
    ["Display Active ArrayList"] = { PT = "Mostrar ArrayList", ES = "Mostrar ArrayList", RU = "ArrayList", IT = "Mostra ArrayList", JA = "ArrayList表示", KO = "ArrayList 표시", ZH = "显示 ArrayList", FR = "ArrayList", DE = "ArrayList" },
    ["ArrayList Carbon transparency (%)"] = { PT = "Transparência do Carbon da ArrayList (%)", ES = "Transparencia del Carbon de ArrayList (%)" },
    ["Transparent ArrayList"] = { PT = "ArrayList transparente", ES = "ArrayList transparente" },
    ["ArrayList Outside Main UI"] = { PT = "ArrayList Fora do Menu", ES = "ArrayList Fuera del Menú", RU = "ArrayList вне меню", IT = "ArrayList Fuori Menu", JA = "メニュー外ArrayList", KO = "외부 ArrayList", ZH = "界面外 ArrayList", FR = "ArrayList externe", DE = "ArrayList extern" },
    ["Detected Screen"] = { PT = "Tela", ES = "Pantalla", RU = "Экран", IT = "Schermo", JA = "画面", KO = "화면", ZH = "分辨率", FR = "Écran", DE = "Bildschirm" },
    ["Re-center Category Columns"] = { PT = "Centralizar Colunas", ES = "Recentrar Columnas", RU = "Центрировать", IT = "Ricentra Colonne", JA = "列を再配置", KO = "정렬", ZH = "居中分类", FR = "Recentrer", DE = "Zentrieren" },
    ["Saves, Teleport & Guide"] = { PT = "Saves e Guia", ES = "Guardado y Guía", RU = "Сохранения и гид", IT = "Salvataggi e Guida", JA = "保存とガイド", KO = "저장 및 가이드", ZH = "保存与指南", FR = "Sauvegarde & Guide", DE = "Speichern & Guide" },
    ["Persist Toggles Across Teleports"] = { PT = "Salvar Módulos no Teleporte", ES = "Guardar Módulos al Teleportar", RU = "Сохранять при ТП", IT = "Mantieni al TP", JA = "TP後も維持", KO = "TP 시 상태 유지", ZH = "传送保留状态", FR = "Garder au TP", DE = "Bei Teleport behalten" },
    ["Temp Save Session on Teleport"] = { PT = "Salvar Sessão Temp no Teleporte", ES = "Guardar Sesión Temp al Teleportar", RU = "Врем. сохранение при ТП", IT = "Salva Sessione Temp al TP", JA = "TP時に一時保存", KO = "TP 시 세션 임시 저장", ZH = "传送时临时保存会话", FR = "Sauvegarde Temp au TP", DE = "Temp-Sitzung bei TP" },
    ["Show Experimental Guide on Start"] = { PT = "Mostrar Guia ao Iniciar", ES = "Mostrar Guía al Iniciar", RU = "Гид при запуске", IT = "Guida all'avvio", JA = "起動時にガイド", KO = "시작 시 가이드", ZH = "启动时显示指南", FR = "Guide au démarrage", DE = "Guide beim Start" },
    ["Save Current Settings"] = { PT = "Salvar Config", ES = "Guardar Config", RU = "Сохранить", IT = "Salva Config", JA = "設定を保存", KO = "설정 저장", ZH = "保存设置", FR = "Enregistrer", DE = "Speichern" },
    ["Load Stored Settings"] = { PT = "Carregar Config", ES = "Cargar Config", RU = "Загрузить", IT = "Carica Config", JA = "設定を読込", KO = "설정 불러오기", ZH = "加载设置", FR = "Charger", DE = "Laden" },
    ["Reset All Settings to Default"] = { PT = "Resetar Tudo", ES = "Reiniciar Todo", RU = "Сбросить всё", IT = "Ripristina Tutto", JA = "全てリセット", KO = "모두 초기화", ZH = "全部重置", FR = "Réinitialiser", DE = "Zurücksetzen" },
    ["Destruct Client GUI Completely"] = { PT = "Fechar NexOs", ES = "Cerrar NexOs", RU = "Закрыть NexOs", IT = "Chiudi NexOs", JA = "NexOsを終了", KO = "NexOs 종료", ZH = "关闭 NexOs", FR = "Fermer NexOs", DE = "NexOs schließen" },

    -- Unified Mobile Compatibility Setup Prompt (Experimental + Remember/Forget/Ignore + Double-Check)
    ["NexOs v1.0  •  Mobile Compatibility & Setup"] = {
        PT = "NexOs v1.0  •  Compatibilidade Mobile", ES = "NexOs v1.0  •  Configuración Móvil",
        RU = "NexOs v1.0  •  Настройка для моб.", IT = "NexOs v1.0  •  Setup Mobile",
        JA = "NexOs v1.0  •  モバイル設定", KO = "NexOs v1.0  •  모바일 설정",
        ZH = "NexOs v1.0  •  移动端适配设置", FR = "NexOs v1.0  •  Configuration Mobile", DE = "NexOs v1.0  •  Mobil-Setup"
    },
    ["⚠ EXPERIMENTAL: Mobile tools (Delta Keyboard / Floating Binds) and UI Translations are experimental."] = {
        PT = "⚠ EXPERIMENTAL: Controles Mobile (Delta Keyboard / Botões Flutuantes) e Traduções são experimentais.",
        ES = "⚠ EXPERIMENTAL: Los controles móviles (Delta Keyboard / Botones) y las traducciones son experimentales.",
        RU = "⚠ ЭКСПЕРИМЕНТ: Мобильные кнопки (Delta Keyboard / Плитки) и переводы UI экспериментальны.",
        IT = "⚠ SPERIMENTALE: Controlli Mobile (Delta Keyboard / Tasti) e Traduzioni sono sperimentali.",
        JA = "⚠ 実験的機能: モバイル操作（Delta Keyboard / 浮遊ボタン）およびUI翻訳は実験段階です。",
        KO = "⚠ 실험적 기능: 모바일 조작(Delta Keyboard / 플로팅 버튼) 및 UI 번역은 실험 기능입니다.",
        ZH = "⚠ 实验性提示：移动端控制（Delta 键盘 / 悬浮按键）与界面翻译均处于实验阶段。",
        FR = "⚠ EXPÉRIMENTAL : Les contrôles mobiles (Delta Keyboard / Boutons) et traductions sont expérimentaux.",
        DE = "⚠ EXPERIMENTELL: Mobile Steuerung (Delta Keyboard / Buttons) & Übersetzungen sind experimentell."
    },
    ["You were identified as a Mobile player. Select which helpers you want enabled:"] = {
        PT = "Você foi identificado como jogador Mobile. Escolha o que deseja ativar:",
        ES = "Se te identificó como jugador Móvil. Elige qué ayudas quieres activar:",
        RU = "Вы определены как мобильный игрок. Выберите нужные помощники:",
        IT = "Sei stato rilevato come utente Mobile. Scegli cosa attivare:",
        JA = "モバイル端末として検出されました。使用する補助機能を選択してください:",
        KO = "모바일 환경으로 감지되었습니다. 사용할 도우미를 선택하세요:",
        ZH = "系统已识别您为移动端玩家，请选择要启用的辅助工具：",
        FR = "Vous avez été identifié sur Mobile. Choisissez vos outils :",
        DE = "Du wurdest als Mobil-Spieler erkannt. Wähle deine Helfer:"
    },
    ["Delta Keyboard (Virtual Touch Keyboard)"] = {
        PT = "Delta Keyboard (Teclado Virtual na Tela)", ES = "Delta Keyboard (Teclado Táctil)",
        RU = "Delta Keyboard (Экранная клавиатура)", IT = "Delta Keyboard (Tastiera Touch)",
        JA = "Delta Keyboard (仮想キーボード)", KO = "Delta Keyboard (가상 키보드)",
        ZH = "Delta Keyboard（虚拟触控键盘）", FR = "Delta Keyboard (Clavier Tactile)", DE = "Delta Keyboard (Touch-Tastatur)"
    },
    ["External virtual keyboard helpful for games/modules requiring keyboard keys."] = {
        PT = "Teclado virtual externo útil para teclas não mapeadas.", ES = "Teclado virtual útil para juegos que requieren teclas.",
        RU = "Внешняя клавиатура для модулей, требующих клавиш.", IT = "Tastiera virtuale utile per tasti non mappati.",
        JA = "キーボード入力が必要な機能向けの外部仮想キーボード。", KO = "키 입력이 필요한 기능용 외부 가상 키보드.",
        ZH = "适合需要键盘按键的模块与游戏的外部虚拟键盘。", FR = "Clavier virtuel utile pour les touches clavier.", DE = "Virtuelle Tastatur für Tasten-Module."
    },
    ["Mobile Floating Binds (NexOs Touch Buttons)"] = {
        PT = "Botões Flutuantes NexOs (Menu & Atalhos)", ES = "Botones Flotantes NexOs (Menú Móvil)",
        RU = "Плавающие кнопки NexOs (Док-меню)", IT = "Tasti Fluttuanti NexOs (Menu Mobile)",
        JA = "NexOs 浮遊ボタン（モバイルメニュー）", KO = "NexOs 플로팅 버튼 (모바일 메뉴)",
        ZH = "NexOs 悬浮按键（触控按钮与底栏）", FR = "Boutons Flottants NexOs (Menu Mobile)", DE = "NexOs Floating-Buttons (Mobil-Menü)"
    },
    ["Native draggable touch shortcuts & bottom Galaxy dock for quick module toggles."] = {
        PT = "Botões arrastáveis na tela e barra Galaxy inferior para atalhos rápidos.",
        ES = "Atajos táctiles arrastrables y barra Galaxy inferior para módulos rápidos.",
        RU = "Перетаскиваемые кнопки и нижняя панель Galaxy для быстрого доступа.",
        IT = "Scorciatoie touch trascinabili e barra Galaxy inferiore.",
        JA = "画面上に配置できるタッチボタンと下部Galaxyドックメニュー。",
        KO = "드래그 가능한 터치 버튼 및 하단 Galaxy 메뉴.",
        ZH = "支持拖拽的屏幕触控快捷键及底部 Galaxy 快捷栏。",
        FR = "Raccourcis tactiles déplaçables et barre Galaxy en bas.",
        DE = "Ziehbare Touch-Buttons & untere Galaxy-Leiste."
    },
    ["Edit / Remember / Forget anytime later in Misc -> Mobile Floating Binds or Settings -> System & Config."] = {
        PT = "Você pode editar, lembrar ou esquecer depois na aba Misc → Binds Flutuantes Mobile ou Configurações → Sistema.",
        ES = "Puedes editar, recordar u olvidar después en Extras → Binds Flotantes o Ajustes → Sistema.",
        RU = "Можно изменить, запомнить или забыть позже во вкладке Разное → Плавающие кнопки или Настройки → Система.",
        IT = "Modificabile o dimenticabile in qualsiasi momento in Varie → Tasti Mobili o Impostazioni → Sistema.",
        JA = "後から Misc → モバイル浮遊ボタン または 設定 → システム でいつでも変更・記憶解除できます。",
        KO = "나중에 기타 → 모바일 플로팅 키 또는 설정 → 시스템에서 언제든 편집/초기화할 수 있습니다.",
        ZH = "随时可在「杂项 → 移动端悬浮按键」或「设置 → 系统设置」中重新编辑或忘记选择。",
        FR = "Modifiable à tout moment dans Divers → Boutons Mobiles ou Paramètres → Système.",
        DE = "Jederzeit bearbeitbar unter Sonstiges → Mobile Buttons oder Einstellungen → System."
    },
    ["Remember Choice"] = { PT = "Lembrar Escolha", ES = "Recordar Elección", RU = "Запомнить выбор", IT = "Ricorda Scelta", JA = "選択を記憶", KO = "선택 기억하기", ZH = "记住选择", FR = "Mémoriser", DE = "Merken" },
    ["Use Once (Ask Next)"] = { PT = "Só Desta Vez", ES = "Solo Esta Vez", RU = "Только сейчас", IT = "Solo Stavolta", JA = "今回のみ適用", KO = "이번만 적용", ZH = "仅本次使用", FR = "Cette fois", DE = "Nur diesmal" },
    ["Ignore"] = { PT = "Ignorar", ES = "Ignorar", RU = "Пропустить", IT = "Ignora", JA = "無視する", KO = "무시하기", ZH = "忽略", FR = "Ignorer", DE = "Ignorieren" },
    ["Forget Saved Choice"] = { PT = "Esquecer Escolha Salva", ES = "Olvidar Elección", RU = "Забыть выбор", IT = "Dimentica Scelta", JA = "保存選択を忘れる", KO = "저장된 선택 잊기", ZH = "忘记已保存选择", FR = "Oublier le choix", DE = "Auswahl vergessen" },
    ["Open Mobile Menu"] = { PT = "Abrir Menu Mobile", ES = "Abrir Menú Móvil", RU = "Открыть Моб. меню", IT = "Apri Menu Mobile", JA = "モバイルメニュー", KO = "모바일 메뉴 열기", ZH = "打开移动端菜单", FR = "Menu Mobile", DE = "Mobil-Menü öffnen" },
    ["Open Mobile Setup Prompt"] = { PT = "Abrir Prompt Mobile (Delta & Botões)", ES = "Abrir Prompt Móvil (Delta y Botones)", RU = "Открыть Моб. настройку", IT = "Apri Prompt Mobile", JA = "モバイル設定を開く", KO = "모바일 설정 창 열기", ZH = "打开移动端设置向导", FR = "Ouvrir Config Mobile", DE = "Mobil-Setup öffnen" },
    ["Double-Check Confirmation"] = { PT = "Dupla Confirmação (Double-Check)", ES = "Doble Confirmación", RU = "Двойное подтверждение", IT = "Doppia Conferma", JA = "最終確認 (ダブルチェック)", KO = "이중 확인 (Double-Check)", ZH = "二次确认", FR = "Double Confirmation", DE = "Doppelte Bestätigung" },
    ["Please review & confirm your choice so it is intentionally applied:"] = {
        PT = "Revise e confirme sua escolha antes de aplicar:",
        ES = "Revisa y confirma tu elección antes de aplicarla:",
        RU = "Проверьте и подтвердите ваш выбор перед применением:",
        IT = "Controlla e conferma la tua scelta prima di applicare:",
        JA = "誤操作防止のため、以下の設定内容を確認してください:",
        KO = "실수 방지를 위해 선택 내용을 한 번 더 확인하세요:",
        ZH = "请在应用前再次确认您的选择：",
        FR = "Vérifiez et confirmez votre choix avant d'appliquer :",
        DE = "Bitte überprüfe und bestätige deine Auswahl:"
    },
    ["Back & Edit"] = { PT = "< Voltar e Editar", ES = "< Volver y Editar", RU = "< Назад", IT = "< Indietro", JA = "< 戻って編集", KO = "< 뒤로 수정", ZH = "< 返回修改", FR = "< Retour", DE = "< Zurück" },
    ["Confirm Choice  ✓"] = { PT = "Confirmar Escolha  ✓", ES = "Confirmar Elección  ✓", RU = "Подтвердить  ✓", IT = "Conferma  ✓", JA = "確定する  ✓", KO = "선택 확정  ✓", ZH = "确认选择  ✓", FR = "Confirmer  ✓", DE = "Bestätigen  ✓" },
    ["Mobile Setup Prompt"] = { PT = "Configuração Mobile", ES = "Configuración Móvil", RU = "Моб. настройка", IT = "Setup Mobile", JA = "モバイル設定", KO = "모바일 설정", ZH = "移动端向导", FR = "Config Mobile", DE = "Mobil-Setup" },
    ["Prompt Remember Mode"] = { PT = "Memória do Prompt", ES = "Memoria del Prompt", RU = "Состояние выбора", IT = "Memoria Prompt", JA = "設定の記憶状態", KO = "프롬프트 기억 상태", ZH = "记住状态", FR = "Mémoire Prompt", DE = "Prompt-Status" },
    ["Remember Current Mobile Setup"] = { PT = "Lembrar Config Mobile Atual", ES = "Recordar Config Móvil Actual", RU = "Запомнить тек. настройку", IT = "Ricorda Setup Attuale", JA = "現在の設定を記憶する", KO = "현재 모바일 설정 기억", ZH = "记住当前移动端设置", FR = "Mémoriser Config", DE = "Aktuelle merken" },
    ["Load Delta Keyboard Now"] = { PT = "Carregar Delta Keyboard Agora", ES = "Cargar Delta Keyboard Ahora", RU = "Загрузить Delta Keyboard", IT = "Carica Delta Keyboard", JA = "Delta Keyboard 読込", KO = "Delta Keyboard 로드", ZH = "立即加载 Delta 键盘", FR = "Charger Delta Keyboard", DE = "Delta Keyboard laden" },
    ["Open Mobile Menu after confirming"] = { PT = "Abrir Menu Mobile após confirmar", ES = "Abrir Menú Móvil tras confirmar", RU = "Открыть Моб. меню после", IT = "Apri Menu Mobile dopo", JA = "確定後にモバイルメニューを開く", KO = "확정 후 모바일 메뉴 열기", ZH = "确认后打开移动端菜单", FR = "Ouvrir Menu Mobile après", DE = "Danach Mobil-Menü öffnen" },
    ["Auto-Open UI on Field Options"] = { PT = "Abrir UI ao Clicar em Campo/Nome", ES = "Abrir UI en Opciones de Campo", RU = "Авто-открытие UI для полей", IT = "Apri UI su Opzioni Campo", JA = "入力欄オプションでUIを開く", KO = "입력 필드 시 UI 바로 열기", ZH = "点击需输入项自动打开界面", FR = "Ouvrir UI sur champs texte", DE = "UI bei Textfeldern öffnen" },
    ["Add Button"] = { PT = "+ Botão", ES = "+ Botón", RU = "+ Кнопка", IT = "+ Tasto", JA = "+ 追加", KO = "+ 버튼", ZH = "+ 按钮", FR = "+ Bouton", DE = "+ Button" },
    ["Edit Field"] = { PT = "Abrir / Campo", ES = "Abrir / Campo", RU = "Настроить", IT = "Modifica", JA = "設定を開く", KO = "설정 열기", ZH = "打开输入", FR = "Configurer", DE = "Feld öffnen" },
    ["Open Options"] = { PT = "Abrir Opções", ES = "Abrir Opciones", RU = "Опции", IT = "Opzioni", JA = "オプション", KO = "옵션 열기", ZH = "打开选项", FR = "Options", DE = "Optionen" },
    ["Disable Mobile UI"] = { PT = "Desabilitar Mobile", ES = "Desactivar Móvil", RU = "Откл. Моб. меню", IT = "Disattiva Mobile", JA = "モバイル無効化", KO = "모바일 끄기", ZH = "禁用悬浮栏", FR = "Désactiver Mobile", DE = "Mobil aus" },
    ["Enable Mobile UI"] = { PT = "Habilitar Mobile", ES = "Activar Móvil", RU = "Вкл. Моб. меню", IT = "Attiva Mobile", JA = "モバイル有効化", KO = "모바일 켜기", ZH = "启用悬浮栏", FR = "Activer Mobile", DE = "Mobil an" },
    ["Hide Mobile Floating Binds (PC)"] = { PT = "Esconder Mobile Binds (PC)", ES = "Ocultar Mobile Binds (PC)", RU = "Скрыть Mobile Binds (ПК)", IT = "Nascondi Mobile Binds (PC)", JA = "Mobile Bindsを隠す (PC)", KO = "Mobile Binds 숨기기 (PC)", ZH = "在 PC 隐藏 Mobile Binds", FR = "Masquer Mobile Binds (PC)", DE = "Mobile Binds (PC) ausblenden" },
    ["Off"] = { PT = "Desl.", ES = "Apagar", RU = "Выкл", IT = "Off", JA = "オフ", KO = "끄기", ZH = "关闭", FR = "Off", DE = "Aus" },

    -- Settings, Customization, HUD, Binds & Chat Missing Keys
    ["Left-click a key button to bind  •  Right-click or press Backspace/Delete to clear  •  Esc to cancel"] = {
        PT = "Clique esq. para definir tecla  •  Clique dir. ou Backspace/Delete para limpar  •  Esc cancela",
        ES = "Clic izq. para asignar tecla  •  Clic der. o Backspace/Delete para limpiar  •  Esc cancela",
        RU = "ЛКМ — назначить  •  ПКМ или Backspace/Del — очистить  •  Esc — отмена",
        IT = "Clic sx per assegnare  •  Clic dx o Backspace/Canc per pulire  •  Esc annulla",
        JA = "左クリックで割り当て  •  右クリック / Backspace で解除  •  Esc でキャンセル",
        KO = "좌클릭: 키 지정  •  우클릭 / Backspace: 해제  •  Esc: 취소",
        ZH = "左键绑定按键  •  右键或 Backspace/Delete 清除  •  Esc 取消",
        FR = "Clic gauche pour lier  •  Clic droit ou Backspace pour effacer  •  Échap annuler",
        DE = "Linksklick: Belegen  •  Rechtsklick / Backspace: Löschen  •  Esc: Abbrechen"
    },
    ["Network Chat Hub"] = { PT = "Chat de Rede", ES = "Chat de Red", RU = "Сетевой чат", IT = "Chat di Rete", JA = "ネットチャット", KO = "네트워크 채팅", ZH = "网络聊天中心", FR = "Chat Réseau", DE = "Netzwerk-Chat" },
    ["Chat Window"] = { PT = "Janela do Chat", ES = "Ventana de Chat", RU = "Окно чата", IT = "Finestra Chat", JA = "チャット画面", KO = "채팅 창", ZH = "聊天窗口", FR = "Fenêtre Chat", DE = "Chat-Fenster" },
    ["Hide Chat When Viewing Modules"] = { PT = "Ocultar Chat nos Módulos", ES = "Ocultar Chat en Módulos", RU = "Скрывать чат в модулях", IT = "Nascondi Chat su Moduli", JA = "モジュール画面でチャットを隠す", KO = "모듈 화면에서 채팅 숨기기", ZH = "查看模块时隐藏聊天", FR = "Cacher Chat sur Modules", DE = "Chat bei Modulen ausblenden" },
    ["Enable Network Chat Hub"] = { PT = "Abrir Chat de Rede", ES = "Abrir Chat de Red", RU = "Открыть сетевой чат", IT = "Apri Chat di Rete", JA = "ネットチャットを開く", KO = "네트워크 채팅 열기", ZH = "打开网络聊天中心", FR = "Ouvrir Chat Réseau", DE = "Netzwerk-Chat öffnen" },
    ["Launch / Reload External Chat"] = { PT = "Recarregar Chat Externo", ES = "Recargar Chat Externo", RU = "Перезагрузить чат", IT = "Ricarica Chat Esterna", JA = "外部チャット再読込", KO = "외부 채팅 재시작", ZH = "重启外部聊天窗口", FR = "Recharger Chat Externe", DE = "Externen Chat neu laden" },
    ["Quick In-Game Broadcast"] = { PT = "Envio Rápido no Chat", ES = "Envío Rápido en Chat", RU = "Быстрое сообщение", IT = "Invio Rapido Chat", JA = "クイック送信", KO = "빠른 채팅 전송", ZH = "快捷消息发送", FR = "Envoi Rapide Chat", DE = "Schnell-Nachricht" },
    ["Send Chat / Macro Message"] = { PT = "Enviar Mensagem / Macro", ES = "Enviar Mensaje / Macro", RU = "Отправить / Макрос", IT = "Invia Messaggio / Macro", JA = "メッセージ / マクロ送信", KO = "메시지 / 매크로 전송", ZH = "发送聊天 / 宏消息", FR = "Envoyer Message / Macro", DE = "Nachricht / Makro senden" },
    ["Network Users in Server"] = { PT = "Usuários no Servidor", ES = "Usuarios en Servidor", RU = "Пользователи на сервере", IT = "Utenti nel Server", JA = "サーバー内ユーザー", KO = "서버 내 사용자", ZH = "同服在线用户", FR = "Utilisateurs Serveur", DE = "Nutzer auf Server" },
    ["Network User Tags (Module)"] = { PT = "Tags de Usuário (Módulo)", ES = "Etiquetas de Red (Módulo)", RU = "Теги игроков (Модуль)", IT = "Tag Utenti (Modulo)", JA = "ネットワークタグ", KO = "네트워크 태그", ZH = "网络用户标识 (模块)", FR = "Tags Réseau (Module)", DE = "Netzwerk-Tags (Modul)" },
    ["Show Network Users HUD"] = { PT = "Mostrar Lista no HUD", ES = "Mostrar Lista en HUD", RU = "Список в HUD", IT = "Mostra Lista HUD", JA = "HUDリストを表示", KO = "HUD 목록 표시", ZH = "显示在线用户 HUD", FR = "Afficher Liste HUD", DE = "HUD-Liste zeigen" },
    ["Show Player Head Tags"] = { PT = "Mostrar Tag na Cabeça", ES = "Mostrar Tag en Cabeza", RU = "Теги над головой", IT = "Tag sopra Testa", JA = "頭上タグを表示", KO = "머리 위 태그 표시", ZH = "显示头顶标识", FR = "Afficher Tag Tête", DE = "Kopf-Tags zeigen" },
    ["Force Refresh Network Users"] = { PT = "Atualizar Lista de Rede", ES = "Actualizar Lista de Red", RU = "Обновить список", IT = "Aggiorna Utenti", JA = "ユーザー一覧更新", KO = "목록 새로고침", ZH = "刷新在线用户", FR = "Actualiser Liste", DE = "Liste aktualisieren" },

    ["Legit Closet"] = { PT = "Closet Discreto", ES = "Closet Discreto", RU = "Легит (Closet)", IT = "Legit Discreto", JA = "レジット (自然)", KO = "레짓 (은밀)", ZH = "低调自瞄 (Legit)", FR = "Légit Discret", DE = "Legit Unauffällig" },
    ["Blatant Flight"] = { PT = "Voo & Mobilidade", ES = "Vuelo y Movilidad", RU = "Блейтант (Полёт)", IT = "Volo Completo", JA = "飛行 & 高機動", KO = "고속 비행 (Blatant)", ZH = "高调飞行 (Blatant)", FR = "Vol Blatant", DE = "Blatant Flug" },
    ["Rage Combat"] = { PT = "Combate Agressivo", ES = "Combate Agresivo", RU = "Рейдж (Бой)", IT = "Combattimento Rage", JA = "レイジ (全力戦闘)", KO = "레이지 전투", ZH = "狂暴战斗 (Rage)", FR = "Combat Rage", DE = "Rage Kampf" },
    ["Apply Closet Profile"] = { PT = "Aplicar Perfil Closet", ES = "Aplicar Perfil Closet", RU = "Применить Легит", IT = "Applica Closet", JA = "Legitを適用", KO = "Legit 적용", ZH = "应用低调配置", FR = "Appliquer Closet", DE = "Closet anwenden" },
    ["Apply Blatant Profile"] = { PT = "Aplicar Perfil Blatant", ES = "Aplicar Perfil Blatant", RU = "Применить Полёт", IT = "Applica Blatant", JA = "Blatantを適用", KO = "Blatant 적용", ZH = "应用飞行配置", FR = "Appliquer Blatant", DE = "Blatant anwenden" },
    ["Apply Rage Profile"] = { PT = "Aplicar Perfil Rage", ES = "Aplicar Perfil Rage", RU = "Применить Рейдж", IT = "Applica Rage", JA = "Rageを適用", KO = "Rage 적용", ZH = "应用狂暴配置", FR = "Appliquer Rage", DE = "Rage anwenden" },
    ["Subtle combat & visual assist.\n• WalkSpeed (22) & Jump (55)\n• Smooth Aimbot (FOV 40, Smooth 15)\n• Player Names & Low-Opacity Box ESP"] = {
        PT = "Assistência sutil de combate e visual.\n• Velocidade (22) & Pulo (55)\n• Aimbot Suave (FOV 40, Smooth 15)\n• Nomes & Box ESP discreto",
        ES = "Asistencia sutil de combate y visual.\n• Velocidad (22) y Salto (55)\n• Aimbot Suave (FOV 40, Smooth 15)\n• Nombres y Box ESP sutil",
        RU = "Лёгкая помощь в бою и ESP.\n• Скорость (22) и Прыжок (55)\n• Плавный Aimbot (FOV 40, Smooth 15)\n• Никнеймы и лёгкий Box ESP",
        IT = "Assistenza discreta combattimento/ESP.\n• Velocità (22) & Salto (55)\n• Aimbot Fluido (FOV 40, Smooth 15)\n• Nomi e Box ESP leggero",
        JA = "自然な戦闘補助・ESP。\n• WalkSpeed (22) & Jump (55)\n• 滑らかAimbot (FOV 40, Smooth 15)\n• 名前 & 控えめBox ESP",
        KO = "자연스러운 전투/시야 보조.\n• 속도 (22) & 점프 (55)\n• 부드러운 Aimbot (FOV 40)\n• 이름 & 연한 Box ESP",
        ZH = "隐蔽型辅助与透视。\n• 移速 (22) & 跳跃 (55)\n• 平滑自瞄 (FOV 40, Smooth 15)\n• 玩家名称 & 浅色方框透视",
        FR = "Assistance combat et visuelle subtile.\n• Vitesse (22) & Saut (55)\n• Aimbot Doux (FOV 40, Smooth 15)\n• Noms & Box ESP discret",
        DE = "Dezente Kampf- & Visual-Hilfe.\n• Speed (22) & Sprung (55)\n• Sanfter Aimbot (FOV 40)\n• Namen & dezentes Box-ESP"
    },
    ["High mobility & full awareness.\n• Fly Mode + NoClip + InfJump\n• WalkSpeed (65) & Jump (80)\n• Full ESP (Boxes, Health, Names)"] = {
        PT = "Alta mobilidade e visão total.\n• Fly Mode + NoClip + InfJump\n• Velocidade (65) & Pulo (80)\n• ESP Completo (Caixas, Vida, Nomes)",
        ES = "Alta movilidad y visión completa.\n• Fly Mode + NoClip + InfJump\n• Velocidad (65) y Salto (80)\n• ESP Completo (Cajas, Vida, Nombres)",
        RU = "Высокая мобильность и полный обзор.\n• Fly Mode + NoClip + InfJump\n• Скорость (65) и Прыжок (80)\n• Полный ESP (Боксы, HP, Ники)",
        IT = "Alta mobilità e visione completa.\n• Fly Mode + NoClip + InfJump\n• Velocità (65) & Salto (80)\n• ESP Completo (Box, Vita, Nomi)",
        JA = "高機動＆全ESP。\n• Fly + NoClip + 無限ジャンプ\n• WalkSpeed (65) & Jump (80)\n• フルESP (Box/HP/名前)",
        KO = "고속 기동 및 전체 ESP.\n• 비행 + 노클립 + 무한점프\n• 속도 (65) & 점프 (80)\n• 풀 ESP (박스, 체력, 이름)",
        ZH = "高机动性与全面感知。\n• 飞行 + 穿墙 + 无限跳\n• 移速 (65) & 跳跃 (80)\n• 完整透视 (方框/血量/名字)",
        FR = "Haute mobilité et vision totale.\n• Fly + NoClip + InfJump\n• Vitesse (65) & Saut (80)\n• ESP Complet (Boîtes, Vie, Noms)",
        DE = "Hohe Mobilität & volle Übersicht.\n• Fly + NoClip + InfJump\n• Speed (65) & Sprung (80)\n• Volles ESP (Boxen, HP, Namen)"
    },
    ["Maximum aggressive utilities.\n• Fly + NoClip + Anti-Void\n• Tool Kill Aura + Instant Aimbot (FOV 600)\n• Instant Prompts"] = {
        PT = "Utilidades agressivas máximas.\n• Fly + NoClip + Anti-Void\n• Tool Kill Aura + Aimbot Rápido (FOV 600)\n• Prompts Instantâneos",
        ES = "Utilidades agresivas máximas.\n• Fly + NoClip + Anti-Void\n• Tool Kill Aura + Aimbot Instantáneo (FOV 600)\n• Prompts Instantáneos",
        RU = "Максимум агрессивных функций.\n• Fly + NoClip + Anti-Void\n• Kill Aura + Мгновенный Aimbot (FOV 600)\n• Мгновенные промпты",
        IT = "Massime utilità aggressive.\n• Fly + NoClip + Anti-Void\n• Tool Kill Aura + Aimbot Istantaneo\n• Prompt Istantanei",
        JA = "最大戦闘向け設定。\n• Fly + NoClip + Anti-Void\n• Kill Aura + 高速Aimbot (FOV 600)\n• 即時インタラクト",
        KO = "최대 공격형 프리셋.\n• 비행 + 노클립 + 낙하방지\n• 킬오라 + 즉시 에임봇 (FOV 600)\n• 즉시 상호작용",
        ZH = "最强战斗工具组合。\n• 飞行 + 穿墙 + 防掉落\n• 杀戮光环 + 瞬瞄 (FOV 600)\n• 瞬间交互提示",
        FR = "Utilitaires offensifs maximum.\n• Fly + NoClip + Anti-Void\n• Kill Aura + Aimbot Instantané\n• Prompts Instantanés",
        DE = "Maximale Kampf-Utilities.\n• Fly + NoClip + Anti-Void\n• Kill Aura + Sofort-Aimbot (FOV 600)\n• Sofortige Prompts"
    },
    ["Quick Reset & Safety"] = { PT = "Reset Rápido e Segurança", ES = "Reinicio y Seguridad", RU = "Сброс и защита", IT = "Reset e Sicurezza", JA = "リセットと安全", KO = "빠른 초기화 및 안전", ZH = "快速重置与安全", FR = "Réinitialisation", DE = "Reset & Sicherheit" },
    ["Galaxy Starfield BG"] = { PT = "Fundo Estrelado Galaxy", ES = "Fondo Estelar Galaxy", RU = "Фон Галактики", IT = "Sfondo Galaxy", JA = "Galaxy 星空背景", KO = "Galaxy 별 배경", ZH = "Galaxy 星空背景", FR = "Fond Galaxy", DE = "Galaxy-Hintergrund" },
    ["Galaxy Custom Hex BG"] = { PT = "Cor Hex Fundo Galaxy", ES = "Color Hex Fondo Galaxy", RU = "Свой цвет Galaxy", IT = "Colore Hex Galaxy", JA = "Galaxy カスタム色", KO = "Galaxy 사용자 색상", ZH = "自定义 Galaxy 背景色", FR = "Hex Fond Galaxy", DE = "Galaxy Hex-Farbe" },
    ["Gradient Angle"] = { PT = "Ângulo do Gradiente", ES = "Ángulo Degradado", RU = "Угол градиента", IT = "Angolo Gradiente", JA = "グラデーション角度", KO = "그라디언트 각도", ZH = "渐变角度", FR = "Angle Dégradé", DE = "Verlaufswinkel" },
    ["Activate Custom Color Mode"] = { PT = "Usar Cor Customizada", ES = "Activar Color Custom", RU = "Свой цвет темы", IT = "Usa Colore Custom", JA = "カスタム色を有効化", KO = "사용자 지정 색상 켜기", ZH = "启用自定义颜色", FR = "Couleur Custom", DE = "Eigene Farbe aktivieren" },
    ["Custom Hex (#RRGGBB)"] = { PT = "Hex Custom (#RRGGBB)", ES = "Hex Custom (#RRGGBB)", RU = "Свой Hex (#RRGGBB)", IT = "Hex Custom (#RRGGBB)", JA = "カスタムHex (#RRGGBB)", KO = "커스텀 Hex (#RRGGBB)", ZH = "自定义颜色 (#RRGGBB)", FR = "Hex Perso (#RRGGBB)", DE = "Eigener Hex (#RRGGBB)" },
    ["Scaling, Sounds & Animations"] = { PT = "Escala, Sons e Animações", ES = "Escala, Sonidos y Anims", RU = "Масштаб, звук и анимации", IT = "Scala, Suoni e Anim.", JA = "スケール・音・アニメ", KO = "배율, 소리 및 애니", ZH = "缩放、音效与动画", FR = "Échelle, Sons & Anims", DE = "Größe, Sound & Anims" },
    ["UI Click Sound Effects"] = { PT = "Efeitos Sonoros UI", ES = "Sonidos de Clic UI", RU = "Звуки кликов UI", IT = "Suoni Clic UI", JA = "UI クリック音", KO = "UI 클릭 효과음", ZH = "界面点击音效", FR = "Sons Clic UI", DE = "UI-Klickgeräusche" },
    ["UI Sound Volume (%)"] = { PT = "Volume dos Sons (%)", ES = "Volumen Sonidos (%)", RU = "Громкость (%)", IT = "Volume Suoni (%)", JA = "音量 (%)", KO = "효과음 볼륨 (%)", ZH = "音效音量 (%)", FR = "Volume Sons (%)", DE = "Lautstärke (%)" },
    ["Header Text Animation"] = { PT = "Animação de Texto", ES = "Animación de Texto", RU = "Анимация текста", IT = "Animazione Testo", JA = "文字アニメーション", KO = "텍스트 애니메이션", ZH = "标题文字动画", FR = "Animation Texte", DE = "Text-Animation" },
    ["Show Toast Notifications"] = { PT = "Notificações Toast", ES = "Notificaciones Toast", RU = "Уведомления (Toast)", IT = "Notifiche Toast", JA = "トースト通知を表示", KO = "토스트 알림 표시", ZH = "显示气泡通知", FR = "Notifications Toast", DE = "Toast-Hinweise" },
    ["Recolor Carbon (EXPERIMENTAL)"] = { PT = "Colorir Carbono (EXP.)", ES = "Teñir Carbono (EXP.)", RU = "Цвет карбона (ЭКСП.)", IT = "Colore Carbon (ESP.)", JA = "カーボン着色 (実験)", KO = "카본 색상 변경 (실험)", ZH = "碳纤维染色 (实验性)", FR = "Teinte Carbone (EXP.)", DE = "Carbon färben (EXP.)" },
    ["Carbon Tint Hex [EXPERIMENTAL]"] = { PT = "Hex Carbono [EXP.]", ES = "Hex Carbono [EXP.]", RU = "Hex карбона [ЭКСП.]", IT = "Hex Carbon [ESP.]", JA = "カーボンHex [実験]", KO = "카본 Hex [실험]", ZH = "碳纤维 Hex [实验]", FR = "Hex Carbone [EXP.]", DE = "Carbon-Hex [EXP.]" },
    ["Text Outline Style"] = { PT = "Contorno do Texto", ES = "Contorno del Texto", RU = "Обводка текста", IT = "Contorno Testo", JA = "文字の輪郭", KO = "텍스트 외곽선", ZH = "文字描边样式", FR = "Contour Texte", DE = "Textkontur" },
    ["HUD Visibility Toggles"] = { PT = "Visibilidade do HUD", ES = "Visibilidad del HUD", RU = "Элементы HUD", IT = "Visibilità HUD", JA = "HUD表示設定", KO = "HUD 표시 설정", ZH = "HUD 显示开关", FR = "Affichage HUD", DE = "HUD-Sichtbarkeit" },
    ["HUD Layout & Quick Actions"] = { PT = "Layout HUD e Ações", ES = "Diseño HUD y Acciones", RU = "Макет HUD", IT = "Layout HUD", JA = "HUD配置と操作", KO = "HUD 배치 및 동작", ZH = "HUD 布局与操作", FR = "Disposition HUD", DE = "HUD-Layout" },
    ["Effective UI Scale"] = { PT = "Escala Efetiva da UI", ES = "Escala Efectiva UI", RU = "Текущий масштаб", IT = "Scala Effettiva", JA = "実効UIスケール", KO = "적용된 UI 배율", ZH = "实际界面缩放", FR = "Échelle Effective", DE = "Aktive Skalierung" },
    ["Reset ArrayList Position"] = { PT = "Resetar Posição ArrayList", ES = "Reiniciar ArrayList", RU = "Сброс ArrayList", IT = "Reimposta ArrayList", JA = "ArrayList位置リセット", KO = "ArrayList 위치 초기화", ZH = "重置 ArrayList 位置", FR = "Réinit. ArrayList", DE = "ArrayList zurücksetzen" },
    ["Target Locker & Friends"] = { PT = "Alvo e Amigos", ES = "Objetivo y Amigos", RU = "Цель и друзья", IT = "Bersaglio e Amici", JA = "ターゲットとフレンド", KO = "타겟 및 친구", ZH = "目标锁定与好友", FR = "Cible & Amis", DE = "Ziel & Freunde" },
    ["Specify Target / Friend"] = { PT = "Definir Alvo / Amigo", ES = "Fijar Objetivo / Amigo", RU = "Ник цели / друга", IT = "Imposta Bersaglio", JA = "ターゲット/フレンド名", KO = "타겟 / 친구 지정", ZH = "指定目标 / 好友", FR = "Définir Cible / Ami", DE = "Ziel / Freund festlegen" },
    ["Clear Friends Cache"] = { PT = "Limpar Lista de Amigos", ES = "Limpiar Amigos", RU = "Очистить друзей", IT = "Svuota Amici", JA = "フレンド消去", KO = "친구 캐시 지우기", ZH = "清除好友缓存", FR = "Vider Amis", DE = "Freunde leeren" },
    ["Macros & Global Bindings"] = { PT = "Macros e Teclas Globais", ES = "Macros y Atajos Globales", RU = "Макросы и бинды", IT = "Macro e Tasti Globali", JA = "マクロと全体キー", KO = "매크로 및 전역 키", ZH = "宏与全局快捷键", FR = "Macros & Raccourcis", DE = "Makros & Tasten" },
    ["Macro Chat Text"] = { PT = "Texto do Macro", ES = "Texto del Macro", RU = "Текст макроса", IT = "Testo Macro", JA = "マクロ送信文", KO = "매크로 채팅 문구", ZH = "宏聊天内容", FR = "Texte Macro", DE = "Makro-Text" },
    ["Trigger Macro Key"] = { PT = "Tecla do Macro", ES = "Tecla de Macro", RU = "Клавиша макроса", IT = "Tasto Macro", JA = "マクロキー", KO = "매크로 키", ZH = "触发宏按键", FR = "Touche Macro", DE = "Makro-Taste" },
    ["Panic Button (Disable All)"] = { PT = "Botão Pânico (Desligar Tudo)", ES = "Botón Pánico (Apagar Todo)", RU = "Кнопка Паники", IT = "Tasto Panico", JA = "緊急全停止キー", KO = "비상 정지 키 (모두 끄기)", ZH = "紧急全关按键", FR = "Touche Panique", DE = "Panik-Taste" },
    ["Grab User ID (Hover)"] = { PT = "Copiar User ID (Mirar)", ES = "Copiar User ID", RU = "Копировать User ID", IT = "Copia User ID", JA = "User ID取得キー", KO = "유저 ID 복사 키", ZH = "获取玩家 ID 按键", FR = "Copier User ID", DE = "User-ID kopieren" },
    ["Executor Capabilities"] = { PT = "Funções do Executor", ES = "Capacidades Executor", RU = "Функции инжектора", IT = "Funzioni Executor", JA = "実行環境機能", KO = "실행기 지원 기능", ZH = "注入器兼容检测", FR = "Fonctions Exécuteur", DE = "Executor-Funktionen" },
    ["Executor"] = { PT = "Executor", ES = "Ejecutor", RU = "Инжектор", IT = "Executor", JA = "実行環境", KO = "실행기", ZH = "注入器", FR = "Exécuteur", DE = "Executor" },
    ["Supported APIs"] = { PT = "APIs Suportadas", ES = "APIs Soportadas", RU = "Поддержка API", IT = "API Supportate", JA = "対応API", KO = "지원 API", ZH = "支持 API", FR = "APIs Supportées", DE = "Unterstützte APIs" },
    ["Module Visibility & Exclusion"] = { PT = "Visibilidade e Ocultação", ES = "Visibilidad de Módulos", RU = "Видимость модулей", IT = "Visibilità Moduli", JA = "モジュール表示管理", KO = "모듈 표시/숨김 관리", ZH = "模块显示与排除", FR = "Visibilité Modules", DE = "Modulsichtbarkeit" },
    ["Enable Hide Selection Mode"] = { PT = "Modo Seleção para Ocultar", ES = "Modo Ocultar al Clic", RU = "Режим скрытия кликом", IT = "Modalità Nascondi", JA = "クリック非表示モード", KO = "클릭 숨김 모드", ZH = "点击隐藏模式", FR = "Mode Masquage", DE = "Ausblend-Modus" },
    ["Hidden Style"] = { PT = "Estilo Oculto", ES = "Estilo Oculto", RU = "Стиль скрытых", IT = "Stile Nascosti", JA = "非表示スタイル", KO = "숨김 스타일", ZH = "隐藏样式", FR = "Style Masqué", DE = "Versteckt-Stil" },
    ["Invisible"] = { PT = "Invisível", ES = "Invisible", RU = "Невидимые", IT = "Invisibile", JA = "完全非表示", KO = "투명 (숨김)", ZH = "隐藏不可见", FR = "Invisible", DE = "Unsichtbar" },
    ["Greyish"] = { PT = "Acinzentado", ES = "Grisáceo", RU = "Серые", IT = "Grigio", JA = "グレー表示", KO = "회색 처리", ZH = "灰暗显示", FR = "Grisé", DE = "Ausgegraut" },
    ["Currently Hidden Modules"] = { PT = "Módulos Ocultos no Momento", ES = "Módulos Ocultos", RU = "Скрытые модули", IT = "Moduli Nascosti", JA = "現在非表示のモジュール", KO = "숨겨진 모듈 목록", ZH = "当前已隐藏模块", FR = "Modules Masqués", DE = "Versteckte Module" },

    -- Checkpoints & Player Logs controls (keeping feature names clear)
    ["Current Place Coords"] = { PT = "Coords deste Place", ES = "Coords de este Place", RU = "Координаты места", IT = "Coordinate Luogo", JA = "現在地座標", KO = "현재 장소 좌표", ZH = "当前位置坐标", FR = "Coords Lieu", DE = "Aktuelle Koordinaten" },
    ["Spawn Places"] = { PT = "Spawn nos Locais", ES = "Spawn en Puntos", RU = "Точки спавна", IT = "Punti Spawn", JA = "リスポーン地点", KO = "자동 스폰 위치", ZH = "重生位置", FR = "Points Spawn", DE = "Spawn-Punkte" },
    ["Open Checkpoints Manager"] = { PT = "Abrir Gerenciador de Checkpoints", ES = "Abrir Gestor de Checkpoints", RU = "Открыть Checkpoints", IT = "Apri Gestore Checkpoint", JA = "チェックポイント管理", KO = "체크포인트 관리자 열기", ZH = "打开检查点管理器", FR = "Ouvrir Checkpoints", DE = "Checkpoints öffnen" },
    ["Quick Save Here (Current Place)"] = { PT = "Salvar Ponto Aqui", ES = "Guardar Punto Aquí", RU = "Быстро сохранить здесь", IT = "Salva Qui", JA = "現在地をクイック保存", KO = "현재 위치 빠른 저장", ZH = "快速保存当前位置", FR = "Sauver Ici", DE = "Hier schnell speichern" },
    ["Teleport to Auto-Spawn Point"] = { PT = "Ir para Ponto Auto-Spawn", ES = "Ir al Punto Auto-Spawn", RU = "ТП к точке спавна", IT = "Vai al Punto Auto-Spawn", JA = "自動スポーン地点へTP", KO = "자동 스폰 위치로 이동", ZH = "传送到自动重生点", FR = "Aller au Spawn Auto", DE = "Zum Auto-Spawn TP" },
    ["Auto-Spawn on Saved Point"] = { PT = "Auto-Spawn no Ponto Salvo", ES = "Auto-Spawn en Punto Guardado", RU = "Авто-спавн на точке", IT = "Auto-Spawn su Punto", JA = "保存地点で自動スポーン", KO = "저장된 지점 자동 스폰", ZH = "出生自动传送至保存点", FR = "Spawn Auto sur Point", DE = "Auto-Spawn am Punkt" },
    ["Show World Beacon Markers"] = { PT = "Mostrar Marcadores 3D", ES = "Mostrar Marcadores 3D", RU = "Маркеры в мире", IT = "Indicatori 3D", JA = "3Dマーカーを表示", KO = "월드 비콘 마커 표시", ZH = "显示 3D 信标标记", FR = "Marqueurs 3D", DE = "3D-Markierungen" },
    ["Open Player Logs Viewer"] = { PT = "Abrir Histórico (Player Logs)", ES = "Abrir Visor de Logs", RU = "Открыть логи игроков", IT = "Apri Registro Giocatori", JA = "プレイヤーログを開く", KO = "플레이어 로그 보기", ZH = "打开玩家日志查看器", FR = "Ouvrir Journaux", DE = "Player Logs öffnen" },
    ["Flush / Save JSON Now"] = { PT = "Salvar JSON Agora", ES = "Guardar JSON Ahora", RU = "Сохранить JSON", IT = "Salva JSON Ora", JA = "JSONを今すぐ保存", KO = "JSON 즉시 저장", ZH = "立即保存 JSON", FR = "Sauver JSON", DE = "JSON speichern" },
    ["Clear Saved Logs"] = { PT = "Limpar Logs Salvos", ES = "Limpiar Logs Guardados", RU = "Очистить логи", IT = "Svuota Log", JA = "保存ログを消去", KO = "저장된 로그 지우기", ZH = "清空已保存日志", FR = "Effacer Journaux", DE = "Gespeicherte Logs leeren" },

    -- Mobile Floating Binds missing keys + 3-Way Mode Selector + PC Easter Egg Warning + v1.0 Changelog
    ["Notice: Mobile Floating Binds is built for Mobile and is EXPERIMENTAL (allowed on PC for testing)."] = {
        PT = "Aviso: Mobile Floating Binds é feito para Celular e é EXPERIMENTAL (liberado no PC para testes).",
        ES = "Aviso: Mobile Floating Binds es para Móvil y es EXPERIMENTAL (permitido en PC para pruebas).",
        RU = "Внимание: Плитки созданы для телефона (ЭКСПЕРИМЕНТ; доступны на ПК для теста).",
        IT = "Avviso: I Tasti Mobili sono per cellulare (SPERIMENTALE; attivo su PC per test).",
        JA = "注意: モバイル浮遊ボタンはスマホ向けで実験的機能です（PCではテスト用）。",
        KO = "안내: 모바일 플로팅 버튼은 모바일용이며 실험적 기능입니다(PC 테스트 허용).",
        ZH = "提示：移动端悬浮按键专为手机设计，属于实验性功能（PC 仅作测试）。",
        FR = "Avis : Les boutons mobiles sont conçus pour mobile (EXPÉRIMENTAL sur PC).",
        DE = "Hinweis: Mobile Buttons sind für Mobilgeräte und EXPERIMENTELL (PC-Test)."
    },
    ["'%s' is disabled in Module Manager"] = {
        PT = "'%s' está oculto/desabilitado no Module Manager",
        ES = "'%s' está deshabilitado en Module Manager",
        RU = "'%s' отключён в менеджере модулей",
        IT = "'%s' è disabilitato nel Module Manager",
        JA = "'%s' はモジュール管理で無効化されています",
        KO = "'%s' 모듈이 모듈 관리자에서 비활성화되었습니다",
        ZH = "“%s”已在模块管理器中禁用",
        FR = "« %s » est désactivé dans le Gestionnaire",
        DE = "'%s' ist im Modul-Manager deaktiviert"
    },
    ["Drag Locked: ON"] = { PT = "Arraste Travado: ON", ES = "Bloqueo Arrastre: ON", RU = "Фиксация: ВКЛ", IT = "Blocco: ON", JA = "移動ロック: ON", KO = "드래그 잠금: ON", ZH = "拖拽锁定：开", FR = "Verrouillé : ON", DE = "Sperre: AN" },
    ["Drag Locked: OFF"] = { PT = "Arraste Travado: OFF", ES = "Bloqueo Arrastre: OFF", RU = "Фиксация: ВЫКЛ", IT = "Blocco: OFF", JA = "移動ロック: OFF", KO = "드래그 잠금: OFF", ZH = "拖拽锁定：关", FR = "Verrouillé : OFF", DE = "Sperre: AUS" },
    ["Search module or key action to pin..."] = { PT = "Buscar módulo ou ação para fixar...", ES = "Buscar módulo o acción...", RU = "Поиск модуля или действия...", IT = "Cerca modulo o azione...", JA = "固定するモジュールや操作を検索...", KO = "고정할 모듈 또는 동작 검색...", ZH = "搜索要添加的模块或按键动作...", FR = "Rechercher module ou action...", DE = "Modul oder Aktion suchen..." },
    ["Remembered"] = { PT = "Lembrado", ES = "Recordado", RU = "Запомнено", IT = "Ricordato", JA = "記憶済み", KO = "기억됨", ZH = "已记住", FR = "Mémorisé", DE = "Gespeichert" },
    ["Ask on Start"] = { PT = "Perguntar ao Iniciar", ES = "Preguntar al Iniciar", RU = "Спрашивать при старте", IT = "Chiedi all'avvio", JA = "起動時に確認", KO = "시작 시 묻기", ZH = "启动时询问", FR = "Demander au démarrage", DE = "Beim Start fragen" },
    ["Floating bind positions reset!"] = { PT = "Posições dos botões resetadas!", ES = "¡Posiciones reiniciadas!", RU = "Позиции сброшены!", IT = "Posizioni reimpostate!", JA = "ボタン位置をリセットしました!", KO = "버튼 위치 초기화됨!", ZH = "悬浮按键位置已重置！", FR = "Positions réinitialisées !", DE = "Positionen zurückgesetzt!" },
    ["Auto-Enable (Arceus X / Delta)"] = { PT = "Auto-Ativar (Arceus X / Delta)", ES = "Auto-Activar (Arceus X / Delta)", RU = "Авто-вкл (Arceus X / Delta)", IT = "Auto-Attiva (Arceus / Delta)", JA = "自動有効化 (Arceus/Delta)", KO = "자동 활성화 (Arceus/Delta)", ZH = "自动启用 (Arceus X / Delta)", FR = "Auto-Activer (Arceus/Delta)", DE = "Auto-Aktivieren (Arceus/Delta)" },
    ["Pinned Shortcuts"] = { PT = "Atalhos Fixados", ES = "Atajos Fijados", RU = "Закреплённые кнопки", IT = "Scorciatoie Fissate", JA = "ピン留めボタン", KO = "고정된 단축키", ZH = "已固定快捷按钮", FR = "Raccourcis Épinglés", DE = "Angepinnte Buttons" },
    ["Button Geometry"] = { PT = "Formato dos Botões", ES = "Forma de Botones", RU = "Форма кнопок", IT = "Forma Tasti", JA = "ボタン形状", KO = "버튼 모양", ZH = "按钮造型", FR = "Forme des Boutons", DE = "Button-Form" },
    ["Size & Visibility"] = { PT = "Tamanho e Opacidade", ES = "Tamaño y Opacidad", RU = "Размер и прозрачность", IT = "Dimensione e Opacità", JA = "サイズと透明度", KO = "크기 및 투명도", ZH = "大小与透明度", FR = "Taille & Opacité", DE = "Größe & Sichtbarkeit" },
    ["NexOs Theme Presets"] = { PT = "Temas do NexOs", ES = "Temas de NexOs", RU = "Темы NexOs", IT = "Temi NexOs", JA = "NexOs テーマ一覧", KO = "NexOs 테마 프리셋", ZH = "NexOs 主题预设", FR = "Thèmes NexOs", DE = "NexOs-Themen" },
    ["Align"] = { PT = "Alinhar", ES = "Alinear", RU = "Выровнять", IT = "Allinea", JA = "整列", KO = "정렬", ZH = "对齐", FR = "Aligner", DE = "Ordnen" },
    ["Reset"] = { PT = "Reset", ES = "Reset", RU = "Сброс", IT = "Reset", JA = "リセット", KO = "초기화", ZH = "重置", FR = "Réinit.", DE = "Reset" },
    ["Lock"] = { PT = "Travar", ES = "Bloquear", RU = "Блок", IT = "Blocca", JA = "固定", KO = "잠금", ZH = "锁定", FR = "Verrou", DE = "Sperren" },
    ["Unlock"] = { PT = "Destravar", ES = "Desbloquear", RU = "Разблок.", IT = "Sblocca", JA = "解除", KO = "해제", ZH = "解锁", FR = "Déverr.", DE = "Lösen" },
    ["Hide NexOs"] = { PT = "Ocultar UI", ES = "Ocultar UI", RU = "Скрыть UI", IT = "Nascondi UI", JA = "UIを隠す", KO = "UI 숨기기", ZH = "隐藏主界面", FR = "Masquer UI", DE = "UI ausblenden" },
    ["Show NexOs"] = { PT = "Abrir NexOs", ES = "Abrir NexOs", RU = "Открыть UI", IT = "Mostra UI", JA = "UIを開く", KO = "UI 열기", ZH = "显示主界面", FR = "Afficher UI", DE = "UI zeigen" },
    ["Button Scale"] = { PT = "Escala dos Botões", ES = "Escala de Botones", RU = "Масштаб кнопок", IT = "Scala Tasti", JA = "ボタン拡大率", KO = "버튼 크기", ZH = "按钮缩放", FR = "Échelle Boutons", DE = "Button-Skala" },
    ["Opacity"] = { PT = "Opacidade", ES = "Opacidad", RU = "Прозрачность", IT = "Opacità", JA = "不透明度", KO = "불투명도", ZH = "不透明度", FR = "Opacité", DE = "Deckkraft" },
    ["ACTIVE"] = { PT = "ATIVO", ES = "ACTIVO", RU = "ВКЛ", IT = "ATTIVO", JA = "有効", KO = "활성", ZH = "已开启", FR = "ACTIF", DE = "AKTIV" },
    ["READY"] = { PT = "PRONTO", ES = "LISTO", RU = "ГОТОВ", IT = "PRONTO", JA = "待機", KO = "대기", ZH = "就绪", FR = "PRÊT", DE = "BEREIT" },
    ["DISABLED"] = { PT = "DESABILITADO", ES = "DESACTIVADO", RU = "ОТКЛ.", IT = "DISATTIVO", JA = "無効", KO = "비활성", ZH = "已禁用", FR = "DÉSACTIVÉ", DE = "DEAKTIVIERT" },

    ["Input Mode"] = { PT = "Modo de Controle", ES = "Modo de Control", RU = "Режим ввода", IT = "Modalità Input", JA = "操作モード", KO = "입력 모드", ZH = "控制模式", FR = "Mode d'Entrée", DE = "Eingabemodus" },
    ["Keyboard"] = { PT = "Teclado", ES = "Teclado", RU = "Клавиатура", IT = "Tastiera", JA = "キーボード", KO = "키보드", ZH = "仅键盘", FR = "Clavier", DE = "Tastatur" },
    ["Modules Only"] = { PT = "Apenas Módulos", ES = "Solo Módulos", RU = "Только модули", IT = "Solo Moduli", JA = "モジュールのみ", KO = "모듈 버튼만", ZH = "仅悬浮模块", FR = "Modules Seuls", DE = "Nur Module" },
    ["Both"] = { PT = "Ambos (Both)", ES = "Ambos (Both)", RU = "Оба варианта", IT = "Entrambi", JA = "両方 (Both)", KO = "둘 다 (Both)", ZH = "两者都要 (Both)", FR = "Les Deux", DE = "Beide" },
    ["Keyboard (Recommended)"] = { PT = "Teclado (Recomendado)", ES = "Teclado (Recomendado)", RU = "Клавиатура (Рекомендуем)", IT = "Tastiera (Consigliato)", JA = "キーボード (推奨)", KO = "키보드 (권장)", ZH = "键盘模式（推荐）", FR = "Clavier (Recommandé)", DE = "Tastatur (Empfohlen)" },
    ["Select control mode (Keyboard, Modules Only, or Both):"] = {
        PT = "Escolha o modo de controle (Teclado, Apenas Módulos ou Ambos):",
        ES = "Elige tu modo de control (Teclado, Solo Módulos o Ambos):",
        RU = "Выберите режим (Клавиатура, Только модули или Оба):",
        IT = "Scegli la modalità (Tastiera, Solo Moduli o Entrambi):",
        JA = "操作モードを選択してください（キーボード / モジュールのみ / 両方）:",
        KO = "제어 모드를 선택하세요 (키보드, 모듈만, 둘 다):",
        ZH = "选择控制方式（仅键盘 / 仅悬浮模块 / 两者并用）：",
        FR = "Choisissez le mode (Clavier, Modules seuls, ou Les deux) :",
        DE = "Steuerungsmodus wählen (Tastatur, Nur Module oder Beide):"
    },
    ["⚠ WARNING (PC): Mobile Floating Binds is made for Mobile & EXPERIMENTAL — it CAN BREAK on PC. Keyboard is strongly recommended on PC!"] = {
        PT = "⚠ AVISO NO PC: Os botões Mobile foram feitos para Celular e são EXPERIMENTAIS — podem QUEBRAR coisas no PC! Usar o Teclado é muito mais recomendado.",
        ES = "⚠ AVISO EN PC: Los botones móviles son para Celular y EXPERIMENTALES — ¡pueden ROMPERSE en PC! Se recomienda usar Teclado.",
        RU = "⚠ ПРЕДУПРЕЖДЕНИЕ (ПК): Мобильные плитки созданы для телефона (ЭКСПЕРИМЕНТ) — на ПК возможны сбои! Рекомендуется клавиатура.",
        IT = "⚠ AVVISO PC: I tasti mobili sono per telefono e SPERIMENTALI — su PC possono rompersi! La tastiera è altamente consigliata.",
        JA = "⚠ PC向け警告: モバイルボタンはスマホ用かつ実験的機能のため、PCでは不具合が起きる可能性があります。キーボード使用を強く推奨します。",
        KO = "⚠ PC 경고: 모바일 플로팅 버튼은 모바일 전용 실험 기능이므로 PC에서 오작동/깨짐이 발생할 수 있습니다. PC에서는 키보드 사용을 권장합니다.",
        ZH = "⚠ PC 端警告：移动端悬浮按钮专为手机开发且处于实验阶段，在 PC 上可能会出现布局或按键冲突问题。强烈建议 PC 玩家使用键盘！",
        FR = "⚠ AVERTISSEMENT PC : Conçu pour mobile et EXPÉRIMENTAL — peut casser sur PC ! Le clavier est fortement recommandé.",
        DE = "⚠ PC-WARNUNG: Für Mobilgeräte entwickelt & EXPERIMENTELL — kann am PC fehlerhaft sein! Tastatur wird dringend empfohlen."
    },
    ["NexOs v1.0  •  Mobile Mode (PC Warning)"] = {
        PT = "NexOs v1.0  •  Modo Mobile no PC (Aviso)",
        ES = "NexOs v1.0  •  Modo Móvil en PC (Aviso)",
        RU = "NexOs v1.0  •  Мобильный режим на ПК",
        IT = "NexOs v1.0  •  Modalità Mobile su PC",
        JA = "NexOs v1.0  •  PC版モバイルモード警告",
        KO = "NexOs v1.0  •  PC 모바일 모드 경고",
        ZH = "NexOs v1.0  •  PC 端开启移动端模式警告",
        FR = "NexOs v1.0  •  Mode Mobile sur PC (Alerte)",
        DE = "NexOs v1.0  •  Mobil-Modus am PC (Warnung)"
    },
    ["You uncovered Mobile Floating Binds on PC! Remember:\n• Built specifically for Mobile touchscreens (EXPERIMENTAL).\n• Layouts or inputs CAN BREAK on PC — Keyboard mode is strongly recommended.\n\nChoose whether you prefer Keyboard, Modules Only, or Both:"] = {
        PT = "Você encontrou o Mobile Floating Binds no PC (Easter Egg)! Lembre-se:\n• Isso foi feito para Celular e ainda é EXPERIMENTAL.\n• Pode QUEBRAR menus, hotbar ou entradas no PC — usar o Teclado é muito mais recomendado.\n\nEscolha abaixo entre Teclado, Apenas Módulos ou Ambos:",
        ES = "¡Encontraste Mobile Floating Binds en PC! Ten en cuenta:\n• Está hecho para Celular y es EXPERIMENTAL.\n• Puede ROMPER menús o controles en PC — se recomienda usar Teclado.\n\nElige entre Teclado, Solo Módulos o Ambos:",
        RU = "Вы открыли скрытый мобильный режим на ПК!\n• Он создан для смартфонов и является ЭКСПЕРИМЕНТАЛЬНЫМ.\n• На ПК возможны поломки интерфейса — рекомендуется Клавиатура.\n\nВыберите: Клавиатура, Только модули или Оба:",
        IT = "Hai sbloccato i Tasti Mobili su PC!\n• Progettato per smartphone (SPERIMENTALE).\n• Può rompere menu o comandi su PC — la tastiera è consigliata.\n\nScegli Tastiera, Solo Moduli o Entrambi:",
        JA = "PC版で隠し機能のモバイルモードを有効化しました：\n・スマホ向けの実験的機能です。\n・PCでは表示や入力が崩れる可能性があるため、キーボード推奨です。\n\n以下から操作モードを選択してください：",
        KO = "PC에서 숨겨진 모바일 플로팅 모드를 발견했습니다!\n• 모바일 터치스크린용 실험 기능입니다.\n• PC에서는 UI나 입력이 깨질 수 있으므로 키보드 사용을 권장합니다.\n\n키보드 / 모듈만 / 둘 다 중 선택하세요:",
        ZH = "您解锁了 PC 端隐藏的移动端悬浮功能！请注意：\n• 该功能专为手机触屏开发，尚处于实验阶段。\n• 在 PC 上可能导致界面或按键冲突，强烈建议使用键盘！\n\n请选择您的使用模式：",
        FR = "Vous avez débloqué les boutons mobiles sur PC !\n• Conçu pour mobile (EXPÉRIMENTAL).\n• Peut casser l'affichage sur PC — le clavier est recommandé.\n\nChoisissez Clavier, Modules seuls ou Les deux :",
        DE = "Du hast Mobile Floating Binds am PC freigeschaltet!\n• Für Smartphones gebaut & EXPERIMENTELL.\n• Kann am PC Fehler verursachen — Tastatur wird empfohlen.\n\nWähle Tastatur, Nur Module oder Beide:"
    },
    ["NexOs v1.0 Changelog"] = {
        PT = "Novidades NexOs v1.0", ES = "Novedades NexOs v1.0", RU = "Обновление NexOs v1.0",
        IT = "Novità NexOs v1.0", JA = "NexOs v1.0 更新履歴", KO = "NexOs v1.0 변경 내역",
        ZH = "NexOs v1.0 更新日志", FR = "Nouveautés NexOs v1.0", DE = "NexOs v1.0 Changelog"
    },
    ["View v1.0 Changelog"] = {
        PT = "Ver Changelog v1.0", ES = "Ver Cambios v1.0", RU = "Список изменений v1.0",
        IT = "Vedi Changelog v1.0", JA = "v1.0 更新履歴を見る", KO = "v1.0 변경사항 보기",
        ZH = "查看 v1.0 更新日志", FR = "Voir Changelog v1.0", DE = "v1.0 Changelog ansehen"
    },
    ["No floating binds pinned. Open Modules -> Actions tab to add."] = {
        PT = "Nenhum atalho flutuante fixado. Abra Módulos -> Ações para adicionar.",
        ES = "No hay botones fijados. Abre Módulos -> Acciones para añadir.",
        RU = "Нет закреплённых кнопок. Откройте Модули -> Действия.",
        IT = "Nessun tasto fissato. Apri Moduli -> Azioni per aggiungerli.",
        JA = "固定ボタンがありません。モジュール -> アクションから追加できます。",
        KO = "고정된 단축 버튼이 없습니다. 모듈 -> 작업에서 추가하세요.",
        ZH = "暂无固定的悬浮按键。打开 模块 -> 动作 标签页即可添加。",
        FR = "Aucun raccourci fixé. Ouvrez Modules -> Actions pour en ajouter.",
        DE = "Keine Buttons angeheftet. Öffne Module -> Aktionen zum Hinzufügen."
    },
    ["active"] = {
        PT = "ativos", ES = "activos", RU = "активно",
        IT = "attivi", JA = "有効", KO = "활성",
        ZH = "已启用", FR = "actifs", DE = "aktiv"
    },
    ["Place Checkpoints"] = {
        PT = "Checkpoints do Mapa", ES = "Puntos de Control", RU = "Чекпоинты места",
        IT = "Checkpoint del Luogo", JA = "チェックポイント", KO = "장소 체크포인트",
        ZH = "地图传送点", FR = "Points de Contrôle", DE = "Ort-Checkpoints"
    },
    ["Player Logs"] = {
        PT = "Registros de Jogadores", ES = "Registro de Jugadores", RU = "Логи игроков",
        IT = "Log Giocatori", JA = "プレイヤーログ", KO = "플레이어 기록",
        ZH = "玩家记录日志", FR = "Journal des Joueurs", DE = "Spieler-Logs"
    },
    ["Mobile Floating Binds enabled"] = {
        PT = "Mobile Floating Binds ativado", ES = "Botones Móviles activados", RU = "Мобильные кнопки включены",
        IT = "Tasti Mobili attivati", JA = "モバイル操作ボタンを有効化しました", KO = "모바일 플로팅 버튼 활성화",
        ZH = "移动端悬浮按键已开启", FR = "Boutons Mobiles activés", DE = "Mobile Buttons aktiviert"
    },
    ["Mobile Floating Binds disabled"] = {
        PT = "Mobile Floating Binds desativado", ES = "Botones Móviles desactivados", RU = "Мобильные кнопки выключены",
        IT = "Tasti Mobili disattivati", JA = "モバイル操作ボタンを無効化しました", KO = "모바일 플로팅 버튼 비활성화",
        ZH = "移动端悬浮按键已关闭", FR = "Boutons Mobiles désactivés", DE = "Mobile Buttons deaktiviert"
    },
    ["Show Mobile Pill Dock (PC)"] = {
        PT = "Mostrar Dock Mobile (PC)", ES = "Mostrar Dock Móvil (PC)", RU = "Показать мобильный док (ПК)",
        IT = "Mostra Dock Mobile (PC)", JA = "モバイルドックを表示 (PC)", KO = "모바일 독 표시 (PC)",
        ZH = "显示移动端悬浮底栏 (PC)", FR = "Afficher Dock Mobile (PC)", DE = "Mobile-Dock anzeigen (PC)"
    },
    ["Enable"] = {
        PT = "Ativar", ES = "Activar", RU = "Включить",
        IT = "Attiva", JA = "有効化", KO = "활성화",
        ZH = "启用", FR = "Activer", DE = "Aktivieren"
    },
    ["Disable"] = {
        PT = "Desativar", ES = "Desactivar", RU = "Отключить",
        IT = "Disattiva", JA = "無効化", KO = "비활성화",
        ZH = "禁用", FR = "Désactiver", DE = "Deaktivieren"
    },
    ["Clear"] = {
        PT = "Limpar", ES = "Limpiar", RU = "Очистить",
        IT = "Pulisci", JA = "クリア", KO = "초기화",
        ZH = "清空", FR = "Effacer", DE = "Leeren"
    }
}

local TUTORIAL_COPY = {
    steps = {
        {
            customMode = "menuKey",
            EN = { title = "Choose Menu Toggle Key (Double-Check)", body = "Choose the key used to open/close NexOs. Default is Right CTRL.\n• Click Menu Key to bind a custom key.\n• Required: click the green Confirm button below!" },
            PT = { title = "Escolher Tecla do Menu (Confirme 2x)", body = "Defina a tecla para abrir/fechar o NexOs. O padrão é Right CTRL.\n• Clique em Tecla Menu para trocar.\n• Obrigatório: clique no botão verde Confirmar abaixo!" },
            ES = { title = "Tecla del Menú (Confirmar)", body = "Elige la tecla para abrir/cerrar NexOs (por defecto Right CTRL).\n• Haz clic en Tecla Menú para cambiarla.\n• ¡Haz clic en Confirmar abajo para continuar!" },
            RU = { title = "Клавиша меню (Подтвердите)", body = "Выберите клавишу меню NexOs (по умолчанию Right CTRL).\n• Нажмите на кнопку клавиши для смены.\n• Нажмите зелёную кнопку Подтвердить!" },
            IT = { title = "Tasto Menu (Conferma)", body = "Scegli il tasto per aprire/chiudere NexOs (default Right CTRL).\n• Clicca per cambiare.\n• Premi Conferma in basso!" },
            JA = { title = "メニューキー設定", body = "NexOsを開閉するキーを設定します（初期値: Right CTRL）。\n• 下のボタンで変更し、緑の確認ボタンを押してください。" },
            KO = { title = "메뉴 토글 키 설정", body = "NexOs 메뉴 키를 설정하세요 (기본: Right CTRL).\n• 아래 초록색 확인 버튼을 눌러 계속하세요!" },
            ZH = { title = "设置菜单按键", body = "选择开关 NexOs 的按键（默认 Right CTRL）。\n• 点击按钮更改后，点击绿色确认按钮！" },
            FR = { title = "Touche du Menu", body = "Choisissez la touche pour ouvrir/fermer NexOs (défaut Right CTRL).\n• Cliquez sur Confirmer ci-dessous !" },
            DE = { title = "Menü-Taste wählen", body = "Wähle die Taste für NexOs (Standard Right CTRL).\n• Unten auf Bestätigen klicken!" }
        },
        {
            customMode = "uiScale",
            EN = { title = "Screen Fit & UI Scaling", body = "Adjust UI scale so every window fits cleanly on your screen." },
            PT = { title = "Ajuste de Tela e Escala", body = "Ajuste a escala abaixo até que todas as janelas fiquem legíveis na sua tela." },
            ES = { title = "Ajuste de Pantalla y Escala", body = "Ajusta la escala abajo hasta que todas las ventanas sean cómodas en tu pantalla." },
            RU = { title = "Масштаб экрана", body = "Настройте масштаб интерфейса под ваш экран." },
            IT = { title = "Scala Schermo e UI", body = "Regola la scala UI qui sotto." },
            JA = { title = "画面サイズ & UIスケール", body = "画面に合うようにUIスケールを調整してください。" },
            KO = { title = "화면 맞춤 및 UI 배율", body = "화면에 맞게 아래에서 배율을 조절하세요." },
            ZH = { title = "屏幕适配与缩放", body = "调整下方缩放比例以适配您的屏幕。" },
            FR = { title = "Échelle & Taille UI", body = "Réglez l'échelle ci-dessous pour votre écran." },
            DE = { title = "UI-Skalierung", body = "Passe die UI-Größe unten an deinen Bildschirm an." }
        },
        {
            EN = { title = "How to Set Keybinds", body = "1. Open the Binds tab on the top bar.\n2. Click [none] next to any module.\n3. Press any key (Right-click or Backspace clears).", action = "Open Binds Tab Now" },
            PT = { title = "Como Configurar Atalhos (Binds)", body = "1. Abra a aba Teclas (Binds) na barra superior.\n2. Clique em [none] ao lado do módulo.\n3. Pressione qualquer tecla (Botão direito limpa).", action = "Abrir Aba Binds" },
            ES = { title = "Cómo Configurar Atajos", body = "1. Abre la pestaña Atajos arriba.\n2. Haz clic en [none] junto a un módulo.\n3. Pulsa cualquier tecla (Clic derecho borra).", action = "Abrir Atajos" },
            RU = { title = "Настройка биндов", body = "1. Откройте вкладку Бинды.\n2. Нажмите [none].\n3. Нажмите нужную клавишу.", action = "Открыть Бинды" },
            IT = { title = "Impostare i Tasti", body = "1. Apri Tasti in alto.\n2. Clicca [none].\n3. Premi un tasto.", action = "Apri Tasti" },
            JA = { title = "キーバインド設定", body = "1. 上部バーのキー設定を開く。\n2. [none]をクリックしてキーを押します。", action = "キー設定を開く" },
            KO = { title = "단축키 설정", body = "1. 단축키 탭을 엽니다.\n2. [none] 클릭 후 키를 누르세요.", action = "단축키 열기" },
            ZH = { title = "设置快捷键", body = "1. 打开顶部快捷键标签。\n2. 点击模块旁的 [none] 并按下按键。", action = "打开快捷键" },
            FR = { title = "Configurer Raccourcis", body = "1. Ouvrez Raccourcis.\n2. Cliquez [none] puis appuyez sur une touche.", action = "Ouvrir Raccourcis" },
            DE = { title = "Tasten belegen", body = "1. Tasten-Tab öffnen.\n2. Auf [none] klicken und Taste drücken.", action = "Tasten öffnen" }
        },
        {
            EN = { title = "How to Hide Modules", body = "1. Click Disable Mode on the top bar.\n2. Click modules to hide them.\n3. Restore in Settings → Module Manager.", action = "Open Module Manager" },
            PT = { title = "Como Ocultar Módulos", body = "1. Clique em Ocultar no topo.\n2. Clique nos módulos que quer esconder.\n3. Restaure em Configurações → Gerenciar Módulos.", action = "Abrir Gerenciador" },
            ES = { title = "Cómo Ocultar Módulos", body = "1. Pulsa Ocultar en la barra superior.\n2. Haz clic en los módulos a ocultar.\n3. Restaura en Ajustes → Gestor de Módulos.", action = "Abrir Gestor" },
            RU = { title = "Как скрыть модули", body = "1. Нажмите Скрытие сверху.\n2. Кликните по модулю.\n3. Восстановите в Настройках.", action = "Открыть Модули" },
            IT = { title = "Nascondere Moduli", body = "1. Clicca Nascondi in alto.\n2. Clicca i moduli.\n3. Ripristina in Impostazioni.", action = "Apri Gestore" },
            JA = { title = "モジュール非表示", body = "1. 上部バーの非表示ボタンをON。\n2. 隠したいモジュールをクリック。", action = "モジュール管理" },
            KO = { title = "모듈 숨기기", body = "1. 상단 숨김 버튼을 켭니다.\n2. 숨길 모듈을 클릭하세요.", action = "모듈 관리 열기" },
            ZH = { title = "隐藏模块", body = "1. 点击顶部隐藏模式。\n2. 点击不想显示的模块即可。", action = "模块管理" },
            FR = { title = "Masquer des Modules", body = "1. Cliquez sur Masquer en haut.\n2. Cliquez les modules à cacher.", action = "Gestion Modules" },
            DE = { title = "Module ausblenden", body = "1. Ausblenden oben aktivieren.\n2. Modul anklicken.", action = "Modul-Manager" }
        },
        {
            EN = { title = "ArrayList & HUD Watermark", body = "Customize HUD watermark, coordinates, and active ArrayList under Settings → HUD.", action = "Toggle ArrayList" },
            PT = { title = "ArrayList e Marca d'Água", body = "Configure a marca d'água, coordenadas e a ArrayList em Configurações → HUD.", action = "Alternar ArrayList" },
            ES = { title = "ArrayList y Marca de Agua", body = "Personaliza el HUD, coordenadas y la ArrayList en Ajustes → HUD.", action = "Alternar ArrayList" },
            RU = { title = "ArrayList и HUD", body = "Настройте HUD в Настройки → HUD.", action = "Перекл. ArrayList" },
            IT = { title = "ArrayList e HUD", body = "Configura l'HUD in Impostazioni → HUD.", action = "Attiva ArrayList" },
            JA = { title = "ArrayList & HUD", body = "設定 → HUD で表示をカスタマイズできます。", action = "ArrayList切替" },
            KO = { title = "ArrayList 및 HUD", body = "설정 → HUD에서 표시를 조절하세요.", action = "ArrayList 전환" },
            ZH = { title = "列表与水印 HUD", body = "在 设置 → HUD 中开关显示项。", action = "切换 ArrayList" },
            FR = { title = "ArrayList & HUD", body = "Personnalisez le HUD dans Paramètres → HUD.", action = "Basculer ArrayList" },
            DE = { title = "ArrayList & HUD", body = "Passe das HUD in Einstellungen → HUD an.", action = "ArrayList an/aus" }
        },
        {
            EN = { title = "Client Watermark", body = "The Client Watermark displays NexOs v1.0 on your top-left HUD.\n• Toggle it anytime in Settings → HUD Settings → Display Client Watermark.\n• Use the button below to test it right now!", action = "Toggle Watermark" },
            PT = { title = "Client Watermark (Marca d'água HUD)", body = "A Client Watermark exibe NexOs v1.0 no canto superior esquerdo da tela.\n• Você pode ativar ou desativar em Settings → HUD Settings → Display Client Watermark.\n• Use o botão abaixo para testar instantaneamente!", action = "Alternar Watermark" },
            ES = { title = "Marca de Agua del Cliente", body = "La Marca de Agua muestra NexOs v1.0 en la esquina superior izquierda del HUD.\n• Actívala o desactívala en Ajustes → HUD.\n• ¡Usa el botón de abajo para probarla ahora!", action = "Alternar Marca de Agua" },
            RU = { title = "Водяной знак клиента", body = "Отображает NexOs v1.0 в левом верхнем углу HUD.\n• Можно переключить в Настройки → HUD.\n• Нажмите кнопку ниже, чтобы проверить прямо сейчас!", action = "Перекл. Watermark" },
            IT = { title = "Watermark del Client", body = "Mostra NexOs v1.0 in alto a sinistra nell'HUD.\n• Attivalo o disattivalo in Impostazioni → HUD.\n• Usa il pulsante qui sotto per provarlo subito!", action = "Attiva/Disattiva Watermark" },
            JA = { title = "クライアント透かし (Watermark)", body = "画面左上のHUDに NexOs v1.0 を表示します。\n• 設定 → HUD からいつでも切り替え可能です。\n• 下のボタンで今すぐ切り替えテストができます！", action = "Watermark 切替" },
            KO = { title = "클라이언트 워터마크", body = "화면 왼쪽 상단 HUD에 NexOs v1.0를 표시합니다.\n• 설정 → HUD에서 언제든 켜고 끌 수 있습니다.\n• 아래 버튼으로 바로 테스트해 보세요!", action = "Watermark 전환" },
            ZH = { title = "客户端水印", body = "在屏幕左上角 HUD 显示 NexOs v1.0 水印。\n• 可在 设置 → HUD 中随时开关。\n• 点击下方按钮立即测试！", action = "切换水印" },
            FR = { title = "Filigrane du Client", body = "Affiche NexOs v1.0 en haut à gauche du HUD.\n• Activez ou désactivez-le dans Paramètres → HUD.\n• Utilisez le bouton ci-dessous pour tester maintenant !", action = "Basculer Watermark" },
            DE = { title = "Client-Wasserzeichen", body = "Zeigt NexOs v1.0 oben links im HUD an.\n• Jederzeit unter Einstellungen → HUD umschaltbar.\n• Nutze den Button unten zum sofortigen Testen!", action = "Watermark an/aus" }
        }
    },
    chrome = {
        EN = { guide = "NexOs v1.0  •  Quick Guide", stepFmt = "STEP %d / %d", back = "< Back", next = "Next >", finish = "Finish", skip = "Don't show again", lock = "Confirm Key First" },
        PT = { guide = "NexOs v1.0  •  Guia Rápido", stepFmt = "PASSO %d / %d", back = "< Anterior", next = "Próximo >", finish = "Concluir", skip = "Não mostrar mais", lock = "Confirme Primeiro" },
        ES = { guide = "NexOs v1.0  •  Guía Rápida", stepFmt = "PASO %d / %d", back = "< Atrás", next = "Siguiente >", finish = "Finalizar", skip = "No mostrar más", lock = "Confirma la Tecla" },
        RU = { guide = "NexOs v1.0  •  Гид", stepFmt = "ШАГ %d / %d", back = "< Назад", next = "Далее >", finish = "Готово", skip = "Больше не показывать", lock = "Подтвердите" },
        IT = { guide = "NexOs v1.0  •  Guida", stepFmt = "PASSO %d / %d", back = "< Indietro", next = "Avanti >", finish = "Fine", skip = "Non mostrare più", lock = "Conferma Tasto" },
        JA = { guide = "NexOs v1.0  •  ガイド", stepFmt = "ステップ %d / %d", back = "< 戻る", next = "次へ >", finish = "完了", skip = "今後表示しない", lock = "キー確認" },
        KO = { guide = "NexOs v1.0  •  가이드", stepFmt = "단계 %d / %d", back = "< 이전", next = "다음 >", finish = "완료", skip = "다시 안 보기", lock = "키 확인 필요" },
        ZH = { guide = "NexOs v1.0  •  快速指南", stepFmt = "第 %d / %d 步", back = "< 上一步", next = "下一步 >", finish = "完成", skip = "不再显示", lock = "请先确认" },
        FR = { guide = "NexOs v1.0  •  Guide", stepFmt = "ÉTAPE %d / %d", back = "< Retour", next = "Suivant >", finish = "Terminer", skip = "Ne plus afficher", lock = "Confirmer Touche" },
        DE = { guide = "NexOs v1.0  •  Guide", stepFmt = "SCHRITT %d / %d", back = "< Zurück", next = "Weiter >", finish = "Fertig", skip = "Nicht mehr zeigen", lock = "Taste bestätigen" }
    }
}

local bindings = setmetatable({}, { __mode = "k" })
local listeners = {}

I18n.getLanguage = function()
    local S = State and State.S
    local code = S and (S.UILanguage or S.TutorialLanguage) or "EN"
    if VALID_CODES[code] then return code end
    return "EN"
end

I18n.getLanguageInfo = function(code)
    return VALID_CODES[code or I18n.getLanguage()] or I18n.Languages[1]
end

I18n.getTutorialStepCopy = function(stepIndex)
    local lang = I18n.getLanguage()
    local st = TUTORIAL_COPY.steps[stepIndex]
    if not st then return { title = "", body = "" } end
    return st[lang] or st.EN, st.customMode
end

I18n.getTutorialChrome = function()
    local lang = I18n.getLanguage()
    return TUTORIAL_COPY.chrome[lang] or TUTORIAL_COPY.chrome.EN
end

I18n.t = function(key, ...)
    if type(key) ~= "string" then return tostring(key or "") end
    local lang = I18n.getLanguage()
    local resolved = key
    if lang ~= "EN" then
        local entry = RAW_DICTIONARY[key]
        if entry and entry[lang] then
            resolved = entry[lang]
        end
    end
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, resolved, ...)
        if ok then return formatted end
    end
    return resolved
end

I18n.translateDynamic = function(msg)
    if type(msg) ~= "string" then return tostring(msg or "") end
    local lang = I18n.getLanguage()
    if lang == "EN" then return msg end
    if RAW_DICTIONARY[msg] and RAW_DICTIONARY[msg][lang] then
        return RAW_DICTIONARY[msg][lang]
    end
    local prefixOn = msg:match("^(.+) Enabled!?$")
    if prefixOn and RAW_DICTIONARY[prefixOn] then
        return I18n.t(prefixOn) .. " ✓"
    end
    local prefixOff = msg:match("^(.+) Disabled%.?$")
    if prefixOff and RAW_DICTIONARY[prefixOff] then
        return I18n.t(prefixOff) .. " ✕"
    end
    return msg
end

I18n.bind = function(inst, prop, keyOrFn)
    if not inst then return end
    bindings[inst] = bindings[inst] or {}
    bindings[inst][prop] = keyOrFn
    pcall(function()
        inst[prop] = (type(keyOrFn) == "function") and keyOrFn(I18n) or I18n.t(keyOrFn)
    end)
end

I18n.onLanguageChanged = function(fn)
    if type(fn) == "function" then
        table.insert(listeners, fn)
    end
end

local CHANGELOG_V52 = {
    EN = "• Mobile Floating Binds & Dock: Centered pill selector positioned above player inventory, full Mobile UI auto-open on activation, proper option disabling, and PC Easter-Egg warning.\n• Input Mode Selector: Switch cleanly between Keyboard, Modules Only, and Both.\n• Window Viewport Clamping (PC & Mobile): Category columns, floating panels, and HUDs snap back onto the screen automatically.\n• Place Checkpoints & Player Logs JSON: Per-Place ID teleport checkpoints with editing + structured JSON session logs.\n• Loading Screen Rework, Scroll Zooming & Multi-Language UI: Non-blocking loading bar, smooth Optifine-style zoom, and 10 experimental UI languages.",
    PT = "• Mobile Floating Binds & Dock: Barra centralizada acima do inventário, abertura automática da UI completa ao ativar, desabilitação correta de opções e aviso no PC.\n• Seletor de Modo: Alterne facilmente entre Teclado, Apenas Módulos e Ambos.\n• Retorno Automático para a Tela (PC e Mobile): Colunas de módulos, painéis flutuantes e HUDs voltam para dentro da tela automaticamente.\n• Place Checkpoints & Player Logs JSON: Checkpoints salvos por Place ID com edição + logs de jogadores em JSON.\n• Loading Screen Rework, Scroll Zooming e Traduções: Carregamento não-bloqueante, zoom estilo Optifine e 10 idiomas experimentais.",
    ES = "• Mobile Floating Binds & Dock: Barra centrada sobre el inventario, apertura automática de la UI móvil al activar, opciones deshabilitadas correctamente y aviso en PC.\n• Selector de Modo: Cambia entre Teclado, Solo Módulos y Ambos.\n• Límites de Pantalla (PC y Móvil): Columnas, paneles flotantes y HUDs vuelven a la pantalla automáticamente.\n• Place Checkpoints & Player Logs JSON: Checkpoints por Place ID editables + registros JSON.\n• Nueva Pantalla de Carga, Scroll Zooming y 10 Idiomas (Experimental).",
    RU = "• Мобильные кнопки и док-бар: панель над инвентарём, авто-открытие UI при включении и предупреждение на ПК.\n• Выбор режима: Клавиатура, Только модули или Оба.\n• Возврат окон на экран (ПК и моб.): колонки и панели не уходят за края экрана.\n• Place Checkpoints (по Place ID) и Player Logs JSON.\n• Новый экран загрузки, Scroll Zooming и 10 языков UI (Эксперимент).",
    IT = "• Mobile Floating Binds & Dock: Barra sopra l'inventario, apertura automatica UI mobile e avviso su PC.\n• Selettore Modalità: Tastiera, Solo Moduli o Entrambi.\n• Blocco Schermo (PC e Mobile): Tutte le finestre rientrano automaticamente nello schermo.\n• Place Checkpoints per Place ID & Player Logs JSON.\n• Nuova Loading Screen, Scroll Zooming e 10 Lingue UI (Sperimentale).",
    JA = "• モバイル浮遊ボタン & ドック: インベントリ上に配置、有効化時にフルUIを自動表示、PC版警告を追加。\n• 入力モード切替: キーボード / モジュールのみ / 両方。\n• 画面内クランプ (PC/モバイル): ウィンドウが画面外へ出ないように自動復帰。\n• Place ID別チェックポイント & Player Logs JSON。\n• ローディング刷新・Scroll Zooming・10言語対応（実験的）。",
    KO = "• 모바일 플로팅 버튼 & 독: 인벤토리 위 배치, 활성화 시 전체 UI 자동 열림, PC 경고 추가.\n• 입력 모드 선택: 키보드 / 모듈만 / 둘 다.\n• 화면 이탈 방지 (PC & 모바일): 창이나 모듈을 화면 밖으로 숨겨도 자동 복귀.\n• Place Checkpoints(장소 ID별) & Player Logs JSON.\n• 로딩 화면 개편, Scroll Zooming 및 10개 언어 지원 (실험적).",
    ZH = "• 移动端悬浮按键与底栏：避开物品栏上方居中，启用时自动展开完整界面，新增 PC 端隐藏警告。\n• 模式切换：支持在 仅键盘 / 仅模块 / 两者 之间快速切换。\n• 全界面防移出屏幕 (PC 与移动端)：窗口、模块列和 HUD 拖出边界后自动回弹。\n• 按地图 Place ID 保存传送点与玩家日志 JSON 查看器。\n• 重制加载界面、Optifine 缩放与 10 种实验性界面语言。",
    FR = "• Mobile Floating Binds & Dock : Barre au-dessus de l'inventaire, ouverture auto de l'UI mobile, alerte PC.\n• Sélecteur de Mode : Clavier, Modules seuls ou Les deux.\n• Retour Automatique à l'Écran (PC & Mobile) : Les colonnes et fenêtres reviennent à l'écran.\n• Checkpoints par Place ID & Journaux Joueurs JSON.\n• Nouvel écran de chargement, Zoom Optifine & 10 Langues (Expérimental).",
    DE = "• Mobile Floating Binds & Dock: Leiste über dem Inventar, Auto-Öffnen bei Aktivierung & PC-Warnung.\n• Moduswahl: Tastatur, Nur Module oder Beide.\n• Bildschirm-Begrenzung (PC & Mobil): Alle Fenster schnappen zurück ins Bild.\n• Place Checkpoints pro Place ID & Player Logs JSON.\n• Neuer Ladebildschirm, Scroll Zooming & 10 Sprachen (Experimentell)."
}

I18n.getChangelogV10 = function()
    local lang = I18n.getLanguage()
    local updates = {
        EN = "ArrayList Carbon transparency, Settings search and a redesigned Outfit Inspector.",
        PT = "Transparência do Carbon na ArrayList, busca nas configurações e novo visual do Outfit Inspector.",
        ES = "Transparencia de Carbon en ArrayList, búsqueda en ajustes y nuevo diseño de Outfit Inspector.",
        RU = "Прозрачность Carbon в ArrayList, поиск в настройках и новый вид Outfit Inspector.",
        IT = "Trasparenza Carbon per ArrayList, ricerca nelle impostazioni e nuova grafica di Outfit Inspector.",
        JA = "ArrayList の Carbon 透明度調整、設定の検索、Outfit Inspector のデザイン更新。",
        KO = "ArrayList Carbon 투명도 조절, 설정 검색 및 Outfit Inspector 디자인 개선.",
        ZH = "新增 ArrayList 碳纤维背景透明度调节和设置搜索，更新了 Outfit Inspector 界面。",
        FR = "Transparence du fond Carbon de l’ArrayList, recherche dans les paramètres et nouvelle interface d’Outfit Inspector.",
        DE = "Carbon-Transparenz der ArrayList, Suche in den Einstellungen und neues Design für den Outfit Inspector."
    }
    return (updates[lang] or updates.EN) .. "\n\nv5.2\n" .. (CHANGELOG_V52[lang] or CHANGELOG_V52.EN)
end

I18n.refreshAll = function()
    for inst, props in pairs(bindings) do
        if inst and inst.Parent then
            for prop, keyOrFn in pairs(props) do
                pcall(function()
                    inst[prop] = (type(keyOrFn) == "function") and keyOrFn(I18n) or I18n.t(keyOrFn)
                end)
            end
        else
            bindings[inst] = nil
        end
    end
    for _, fn in ipairs(listeners) do
        pcall(fn, I18n.getLanguage())
    end
end

I18n.setLanguage = function(code, save)
    if not VALID_CODES[code] then return false end
    if State and State.S then
        State.S.UILanguage = code
        State.S.TutorialLanguage = code
    end
    I18n.refreshAll()
    if save ~= false and VH.Config and VH.Config.saveConfig then
        pcall(VH.Config.saveConfig)
    end
    return true
end

VH.I18n = I18n
return I18n
