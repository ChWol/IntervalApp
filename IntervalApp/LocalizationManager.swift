import SwiftUI
import Combine

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case german = "de"
    case french = "fr"
    case spanish = "es"
    case portuguese = "pt"
    case italian = "it"
    case arabic = "ar"
    case chinese = "zh"
    case japanese = "ja"
    case korean = "ko"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .english: return "English"
        case .german: return "Deutsch"
        case .french: return "Français"
        case .spanish: return "Español"
        case .portuguese: return "Português"
        case .italian: return "Italiano"
        case .arabic: return "العربية"
        case .chinese: return "中文"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        }
    }
    
    static var systemDefault: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier.lowercased() ?? "en"
        if code.hasPrefix("de") { return .german }
        if code.hasPrefix("fr") { return .french }
        if code.hasPrefix("es") { return .spanish }
        if code.hasPrefix("pt") { return .portuguese }
        if code.hasPrefix("it") { return .italian }
        if code.hasPrefix("ar") { return .arabic }
        if code.hasPrefix("zh") { return .chinese }
        if code.hasPrefix("ja") { return .japanese }
        if code.hasPrefix("ko") { return .korean }
        return .english
    }
    
    var locale: Locale {
        switch self {
        case .english: return Locale(identifier: "en_US")
        case .german: return Locale(identifier: "de_DE")
        case .french: return Locale(identifier: "fr_FR")
        case .spanish: return Locale(identifier: "es_ES")
        case .portuguese: return Locale(identifier: "pt_PT")
        case .italian: return Locale(identifier: "it_IT")
        case .arabic: return Locale(identifier: "ar_SA")
        case .chinese: return Locale(identifier: "zh_CN")
        case .japanese: return Locale(identifier: "ja_JP")
        case .korean: return Locale(identifier: "ko_KR")
        }
    }
}

class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()
    
    @AppStorage("appLanguage") var currentLanguage: AppLanguage = .systemDefault {
        didSet {
            objectWillChange.send()
        }
    }
    
    func string(for key: String) -> String {
        if let onboarding = OnboardingTranslations.string(for: key, language: currentLanguage) {
            return onboarding
        }
        guard let dict = strings[key] else { return key }
        return dict[currentLanguage] ?? dict[.english] ?? key
    }

    func hasTranslation(for key: String, language: AppLanguage) -> Bool {
        OnboardingTranslations.string(for: key, language: language) != nil || strings[key]?[language] != nil
    }
    
    private let strings: [String: [AppLanguage: String]] = [
        // Categories Upper
        "1 HOUR": [
            .english: "1 HOUR", .german: "1 STUNDE", .french: "1 HEURE",
            .spanish: "1 HORA", .portuguese: "1 HORA", .italian: "1 ORA",
            .arabic: "ساعة واحدة", .chinese: "1小时", .japanese: "1時間", .korean: "1시간"
        ],
        "1 DAY": [
            .english: "1 DAY", .german: "1 TAG", .french: "1 JOUR",
            .spanish: "1 DÍA", .portuguese: "1 DIA", .italian: "1 GIORNO",
            .arabic: "يوم واحد", .chinese: "1天", .japanese: "1日", .korean: "1일"
        ],
        "1 WEEK": [
            .english: "1 WEEK", .german: "1 WOCHE", .french: "1 SEMAINE",
            .spanish: "1 SEMANA", .portuguese: "1 SEMANA", .italian: "1 SETTIMANA",
            .arabic: "أسبوع واحد", .chinese: "1周", .japanese: "1週間", .korean: "1주일"
        ],
        "1 MONTH": [
            .english: "1 MONTH", .german: "1 MONAT", .french: "1 MOIS",
            .spanish: "1 MES", .portuguese: "1 MÊS", .italian: "1 MESE",
            .arabic: "شهر واحد", .chinese: "1个月", .japanese: "1ヶ月", .korean: "1개월"
        ],
        "1 YEAR": [
            .english: "1 YEAR", .german: "1 JAHR", .french: "1 AN",
            .spanish: "1 AÑO", .portuguese: "1 ANO", .italian: "1 ANNO",
            .arabic: "سنة واحدة", .chinese: "1年", .japanese: "1年", .korean: "1년"
        ],
        
        // Interval Titles (for dropdown menus)
        "1 Hour": [
            .english: "1 Hour", .german: "1 Stunde", .french: "1 Heure",
            .spanish: "1 Hora", .portuguese: "1 Hora", .italian: "1 Ora",
            .arabic: "ساعة واحدة", .chinese: "1小时", .japanese: "1時間", .korean: "1시간"
        ],
        "1 Day": [
            .english: "1 Day", .german: "1 Tag", .french: "1 Jour",
            .spanish: "1 Día", .portuguese: "1 Dia", .italian: "1 Giorno",
            .arabic: "يوم واحد", .chinese: "1天", .japanese: "1日", .korean: "1일"
        ],
        "1 Week": [
            .english: "1 Week", .german: "1 Woche", .french: "1 Semaine",
            .spanish: "1 Semana", .portuguese: "1 Semana", .italian: "1 Settimana",
            .arabic: "أسبوع واحد", .chinese: "1周", .japanese: "1週間", .korean: "1주일"
        ],
        "1 Month": [
            .english: "1 Month", .german: "1 Monat", .french: "1 Mois",
            .spanish: "1 Mes", .portuguese: "1 Mês", .italian: "1 Mese",
            .arabic: "شهر واحد", .chinese: "1个月", .japanese: "1ヶ月", .korean: "1개월"
        ],
        "1 Year": [
            .english: "1 Year", .german: "1 Jahr", .french: "1 An",
            .spanish: "1 Año", .portuguese: "1 Ano", .italian: "1 Anno",
            .arabic: "سنة واحدة", .chinese: "1年", .japanese: "1年", .korean: "1년"
        ],
        
        // UI Action Labels
        "Add task...": [
            .english: "Add task...", .german: "Aufgabe hinzufügen...", .french: "Ajouter une tâche...",
            .spanish: "Añadir tarea...", .portuguese: "Adicionar tarefa...", .italian: "Aggiungi attività...",
            .arabic: "إضافة مهمة...", .chinese: "添加任务...", .japanese: "タスクを追加...", .korean: "할 일 추가..."
        ],
        "New List": [
            .english: "New List", .german: "Neue Liste", .french: "Nouvelle liste",
            .spanish: "Nueva lista", .portuguese: "Nova lista", .italian: "Nuova lista",
            .arabic: "قائمة جديدة", .chinese: "新建列表", .japanese: "新規リスト", .korean: "새 목록"
        ],
        "List name...": [
            .english: "List name...", .german: "Listenname...", .french: "Nom de la liste...",
            .spanish: "Nombre de la lista...", .portuguese: "Nome da lista...", .italian: "Nome della lista...",
            .arabic: "اسم القائمة...", .chinese: "列表名称...", .japanese: "リスト名...", .korean: "목록 이름..."
        ],
        "No custom lists created yet.": [
            .english: "No custom lists created yet.",
            .german: "Noch keine Listen erstellt.",
            .french: "Aucune liste créée.",
            .spanish: "Aún no se han creado listas.",
            .portuguese: "Nenhuma lista personalizada criada ainda.",
            .italian: "Nessuna lista personalizzata creata.",
            .arabic: "لم يتم إنشاء قوائم بعد.",
            .chinese: "暂无自定义列表。",
            .japanese: "カスタムリストがまだありません。",
            .korean: "아직 생성된 목록이 없습니다."
        ],
        "Create First List": [
            .english: "Create First List", .german: "Erste Liste erstellen", .french: "Créer la première liste",
            .spanish: "Crear primera lista", .portuguese: "Criar primeira lista", .italian: "Crea prima lista",
            .arabic: "إنشاء القائمة الأولى", .chinese: "创建第一个列表", .japanese: "最初のリストを作成", .korean: "첫 번째 목록 만들기"
        ],
        "Item...": [
            .english: "Item...", .german: "Eintrag...", .french: "Élément...",
            .spanish: "Elemento...", .portuguese: "Item...", .italian: "Elemento...",
            .arabic: "عنصر...", .chinese: "事项...", .japanese: "アイテム...", .korean: "항목..."
        ],
        "Add Item": [
            .english: "Add Item", .german: "Eintrag hinzufügen", .french: "Ajouter un élément",
            .spanish: "Añadir elemento", .portuguese: "Adicionar item", .italian: "Aggiungi elemento",
            .arabic: "إضافة عنصر", .chinese: "添加事项", .japanese: "アイテムを追加", .korean: "항목 추가"
        ],
        "ITEMS": [
            .english: "ITEMS", .german: "EINTRÄGE", .french: "ÉLÉMENTS",
            .spanish: "ELEMENTOS", .portuguese: "ITENS", .italian: "ELEMENTI",
            .arabic: "العناصر", .chinese: "事项", .japanese: "アイテム", .korean: "항목"
        ],
        "COMPLETED": [
            .english: "COMPLETED", .german: "ERLEDIGT", .french: "TERMINÉ",
            .spanish: "COMPLETADO", .portuguese: "CONCLUÍDO", .italian: "COMPLETATO",
            .arabic: "المكتملة", .chinese: "已完成", .japanese: "完了済み", .korean: "완료됨"
        ],
        "Completed": [
            .english: "Completed", .german: "Erledigt", .french: "Terminé",
            .spanish: "Completado", .portuguese: "Concluído", .italian: "Completato",
            .arabic: "المكتملة", .chinese: "已完成", .japanese: "完了済み", .korean: "완료됨"
        ],
        "RECENTLY DELETED": [
            .english: "RECENTLY DELETED", .german: "KÜRZLICH GELÖSCHT", .french: "RÉCEMMENT SUPPRIMÉ",
            .spanish: "ELIMINADO RECIENTEMENTE", .portuguese: "EXCLUÍDO RECENTEMENTE", .italian: "ELIMINATI DI RECENTE",
            .arabic: "المحذوفة مؤخراً", .chinese: "最近删除", .japanese: "最近削除した項目", .korean: "최근 삭제된 항목"
        ],
        "Recently Deleted": [
            .english: "Recently Deleted", .german: "Kürzlich gelöscht", .french: "Récemment supprimé",
            .spanish: "Eliminado recientemente", .portuguese: "Excluído recentemente", .italian: "Eliminati di recente",
            .arabic: "المحذوفة مؤخراً", .chinese: "最近删除", .japanese: "最近削除した項目", .korean: "최근 삭제된 항목"
        ],
        "BIN": [
            .english: "RECENTLY DELETED", .german: "KÜRZLICH GELÖSCHT", .french: "RÉCEMMENT SUPPRIMÉ",
            .spanish: "ELIMINADO RECIENTEMENTE", .portuguese: "EXCLUÍDO RECENTEMENTE", .italian: "ELIMINATI DI RECENTE",
            .arabic: "المحذوفة مؤخراً", .chinese: "最近删除", .japanese: "最近削除した項目", .korean: "최근 삭제된 항목"
        ],
        "Empty Bin": [
            .english: "Empty Bin", .german: "Papierkorb leeren", .french: "Vider la corbeille",
            .spanish: "Vaciar papelera", .portuguese: "Esvaziar lixeira", .italian: "Svuota cestino",
            .arabic: "إفراغ المحذوفات", .chinese: "清空回收站", .japanese: "ごみ箱を空にする", .korean: "휴지통 비우기"
        ],
        "Clear All": [
            .english: "Clear All", .german: "Alle löschen", .french: "Tout effacer",
            .spanish: "Borrar todo", .portuguese: "Limpar tudo", .italian: "Cancella tutto",
            .arabic: "مسح الكل", .chinese: "清空全部", .japanese: "すべて削除", .korean: "모두 지우기"
        ],
        "Clear all": [
            .english: "Clear all", .german: "Alle löschen", .french: "Tout effacer",
            .spanish: "Borrar todo", .portuguese: "Limpar tudo", .italian: "Cancella tutto",
            .arabic: "مسح الكل", .chinese: "清空全部", .japanese: "すべて削除", .korean: "모두 지우기"
        ],
        "Show Less": [
            .english: "Show Less", .german: "Weniger anzeigen", .french: "Afficher moins",
            .spanish: "Mostrar menos", .portuguese: "Mostrar menos", .italian: "Mostra meno",
            .arabic: "عرض أقل", .chinese: "收起", .japanese: "折りたたむ", .korean: "간략히 보기"
        ],
        "Show All": [
            .english: "Show All", .german: "Alle anzeigen", .french: "Tout afficher",
            .spanish: "Mostrar todo", .portuguese: "Mostrar tudo", .italian: "Mostra tutto",
            .arabic: "عرض الكل", .chinese: "显示全部", .japanese: "すべて表示", .korean: "모두 보기"
        ],
        "Show More": [
            .english: "Show More", .german: "Mehr anzeigen", .french: "Afficher plus",
            .spanish: "Mostrar más", .portuguese: "Mostrar mais", .italian: "Mostra altro",
            .arabic: "عرض المزيد", .chinese: "展开更多", .japanese: "さらに表示", .korean: "더 보기"
        ],
        "Rename habit": [
            .english: "Rename habit", .german: "Gewohnheit umbenennen", .french: "Renommer l’habitude",
            .spanish: "Cambiar nombre del hábito", .portuguese: "Renomear hábito", .italian: "Rinomina abitudine",
            .arabic: "إعادة تسمية العادة", .chinese: "重命名习惯", .japanese: "習慣の名前を変更", .korean: "습관 이름 변경"
        ],
        "Rename": [
            .english: "Rename", .german: "Umbenennen", .french: "Renommer",
            .spanish: "Cambiar nombre", .portuguese: "Renomear", .italian: "Rinomina",
            .arabic: "إعادة تسمية", .chinese: "重命名", .japanese: "名前を変更", .korean: "이름 변경"
        ],
        "Change rhythm": [
            .english: "Change rhythm", .german: "Rhythmus ändern", .french: "Modifier le rythme",
            .spanish: "Cambiar ritmo", .portuguese: "Alterar ritmo", .italian: "Cambia ritmo",
            .arabic: "تغيير الإيقاع", .chinese: "更改频率", .japanese: "頻度を変更", .korean: "주기 변경"
        ],
        "Save": [
            .english: "Save", .german: "Speichern", .french: "Enregistrer",
            .spanish: "Guardar", .portuguese: "Guardar", .italian: "Salva",
            .arabic: "حفظ", .chinese: "保存", .japanese: "保存", .korean: "저장"
        ],
        "Name": [
            .english: "Name", .german: "Name", .french: "Nom",
            .spanish: "Nombre", .portuguese: "Nome", .italian: "Nome",
            .arabic: "الاسم", .chinese: "名称", .japanese: "名前", .korean: "이름"
        ],
        "TRANSFER TO TASK": [
            .english: "TRANSFER TO TASK", .german: "IN AUFGABE UMWANDELN", .french: "TRANSFÉRER EN TÂCHE",
            .spanish: "TRANSFERIR A TAREA", .portuguese: "TRANSFERIR PARA TAREFA", .italian: "TRASFERISCI IN ATTIVITÀ",
            .arabic: "تحويل إلى مهمة", .chinese: "转换为任务", .japanese: "タスクに変換", .korean: "할 일로 전환"
        ],
        
        // Migration Modals
        "Skip": [
            .english: "Skip", .german: "Überspringen", .french: "Ignorer",
            .spanish: "Omitir", .portuguese: "Pular", .italian: "Salta",
            .arabic: "تخطي", .chinese: "跳过", .japanese: "スキップ", .korean: "건너뛰기"
        ],
        "Migrate": [
            .english: "Migrate", .german: "Übertragen", .french: "Transférer",
            .spanish: "Transferir", .portuguese: "Transferir", .italian: "Trasferisci",
            .arabic: "نقل", .chinese: "迁移", .japanese: "移行", .korean: "이동"
        ],
        "Commit": [
            .english: "Commit", .german: "Festlegen", .french: "Valider",
            .spanish: "Confirmar", .portuguese: "Confirmar", .italian: "Conferma",
            .arabic: "تأكيد", .chinese: "确定", .japanese: "確定", .korean: "확인"
        ],
        "FROM YOUR DAY": [
            .english: "FROM YOUR DAY", .german: "AUS DEINEM TAG", .french: "DE VOTRE JOURNÉE",
            .spanish: "DE TU DÍA", .portuguese: "DO SEU DIA", .italian: "DALLA TUA GIORNATA",
            .arabic: "من يومك", .chinese: "来自今日", .japanese: "本日のリストから", .korean: "오늘의 목록에서"
        ],
        "Migrate Tasks": [
            .english: "Migrate Tasks", .german: "Aufgaben übertragen", .french: "Transférer les tâches",
            .spanish: "Transferir tareas", .portuguese: "Transferir tarefas", .italian: "Trasferisci attività",
            .arabic: "نقل المهام", .chinese: "迁移任务", .japanese: "タスクを移行", .korean: "할 일 이동"
        ],
        "Nothing left in your 1 Day list.": [
            .english: "Nothing left in your 1 Day list.",
            .german: "Keine offenen Aufgaben in deiner 1-Tag-Liste.",
            .french: "Rien dans votre liste 1 Jour.",
            .spanish: "No queda nada en tu lista de 1 Día.",
            .portuguese: "Nada restante na sua lista de 1 Dia.",
            .italian: "Niente rimasto nella lista di 1 Giorno.",
            .arabic: "لا توجد مهام متبقية في قائمة اليوم.",
            .chinese: "今日列表中已无任务。",
            .japanese: "本日のリストに残っているタスクはありません。",
            .korean: "오늘 목록에 남은 할 일이 없습니다."
        ],
        "No habits left for this period.": [
            .english: "No habits left for this period.",
            .german: "Keine Gewohnheiten für diesen Zeitraum offen.",
            .french: "Aucune habitude restante pour cette période.",
            .spanish: "No quedan hábitos para este periodo.",
            .portuguese: "Nenhum hábito restante para este período.",
            .italian: "Nessuna abitudine rimasta per questo periodo.",
            .arabic: "لا توجد عادات متبقية لهذه الفترة.",
            .chinese: "本周期暂无待办习惯。",
            .japanese: "この期間に残っている習慣はありません。",
            .korean: "이 기간에 남은 습관이 없습니다."
        ],
        "No incomplete tasks available to transfer.": [
            .english: "No incomplete tasks available to transfer.",
            .german: "Keine offenen Aufgaben zum Übertragen vorhanden.",
            .french: "Aucune tâche incomplète à transférer.",
            .spanish: "No hay tareas incompletas para transferir.",
            .portuguese: "Nenhuma tarefa incompleta para transferir.",
            .italian: "Nessuna attività incompleta da trasferire.",
            .arabic: "لا توجد مهام غير مكتملة للنقل.",
            .chinese: "无未完成任务可迁移。",
            .japanese: "移行可能な未完了タスクはありません。",
            .korean: "이동할 미완료 할 일이 없습니다."
        ],
        "You've been meaning to do these tasks for the past 3 hours — move to your Day overview to regain focus?": [
            .english: "You've been meaning to do these tasks for the past 3 hours — move to your Day overview to regain focus?",
            .german: "Diese Aufgaben stehen seit 3 Stunden in deiner 1-Stunden-Liste — in die Tagesübersicht verschieben, um Fokus zu gewinnen?",
            .french: "Vous prévoyez ces tâches depuis 3 heures — les déplacer vers l'aperçu du jour pour retrouver votre concentration ?",
            .spanish: "Llevas 3 horas intentando hacer estas tareas — ¿moverlas a tu vista diaria para recuperar el enfoque?",
            .portuguese: "Você planeja fazer essas tarefas há 3 horas — mover para o resumo do dia para retomar o foco?",
            .italian: "Hai queste attività in sospeso da 3 ore — spostarle nella panoramica del giorno per ritrovare la concentrazione?",
            .arabic: "أردت القيام بهذه المهام خلال الساعات الثلاث الماضية - هل تريد نقلها إلى نظرة اليوم لاستعادة التركيز؟",
            .chinese: "这几项任务已在您的1小时列表中停留超过3小时 — 移至今日概览以重新集中精力？",
            .japanese: "このタスクは過去3時間残っています — 1日の概要に戻して集中を取り戻しますか？",
            .korean: "지난 3시간 동안 이 작업을 진행하려고 했습니다 — 집중력을 되찾기 위해 하루 개요로 이동할까요?"
        ],
        "These tasks have been on your Day list for 2+ days — move to your Week overview?": [
            .english: "These tasks have been on your Day list for 2+ days — move to your Week overview?",
            .german: "Diese Aufgaben stehen seit 2 Tagen auf deiner Tagesliste — in die Wochenübersicht verschieben?",
            .french: "Ces tâches sont sur votre liste du jour depuis 2+ jours — les déplacer vers la semaine ?",
            .spanish: "Estas tareas llevan 2+ días en tu lista diaria — ¿moverlas a la vista semanal?",
            .portuguese: "Estas tarefas estão na sua lista diária há mais de 2 dias — mover para a semana?",
            .italian: "Queste attività sono nella lista del giorno da oltre 2 giorni — spostarle nella settimana?",
            .arabic: "هذه المهام موجودة في قائمة اليوم منذ أكثر من يومين - نقل إلى الأسبوع؟",
            .chinese: "这些任务已在今日列表中停留超过2天 — 移至本周概览？",
            .japanese: "これらのタスクは2日以上本日のリストにあります — 週の概要に移動しますか？",
            .korean: "이 작업은 2일 이상 하루 목록에 있었습니다 — 주간 개요로 이동할까요?"
        ],
        "These tasks have been on your Week list for 2+ weeks — move to your Month overview?": [
            .english: "These tasks have been on your Week list for 2+ weeks — move to your Month overview?",
            .german: "Diese Aufgaben stehen seit 2 Wochen auf deiner Wochenliste — in die Monatsübersicht verschieben?",
            .french: "Ces tâches sont sur votre liste de semaine depuis 2+ semaines — les déplacer vers le mois ?",
            .spanish: "Estas tareas llevan 2+ semanas en tu lista semanal — ¿moverlas a la vista mensual?",
            .portuguese: "Estas tarefas estão na sua lista semanal há mais de 2 semanas — mover para o mês?",
            .italian: "Queste attività sono nella lista settimanale da oltre 2 settimane — spostarle nel mese?",
            .arabic: "هذه المهام موجودة في قائمة الأسبوع منذ أكثر من أسبوعين - نقل إلى الشهر؟",
            .chinese: "这些任务已在周列表中停留超过2周 — 移至本月概览？",
            .japanese: "これらのタスクは2週間以上週のリストにあります — 月の概要に移動しますか？",
            .korean: "이 작업은 2주 이상 주간 목록에 있었습니다 — 월간 개요로 이동할까요?"
        ],
        "These tasks have been on your Month list for 3+ months — move to your Year overview?": [
            .english: "These tasks have been on your Month list for 3+ months — move to your Year overview?",
            .german: "Diese Aufgaben stehen seit 3 Monaten auf deiner Monatsliste — in die Jahresübersicht verschieben?",
            .french: "Ces tâches sont sur votre liste de mois depuis 3+ mois — les déplacer vers l'année ?",
            .spanish: "Estas tareas llevan 3+ meses en tu lista mensual — ¿moverlas a la vista anual?",
            .portuguese: "Estas tarefas estão na sua lista mensal há mais de 3 meses — mover para o ano?",
            .italian: "Queste attività sono nella lista mensile da oltre 3 mesi — spostarle nell'anno?",
            .arabic: "هذه المهام موجودة في قائمة الشهر منذ أكثر من 3 أشهر - نقل إلى السنة؟",
            .chinese: "这些任务已在月列表中停留超过3个月 — 移至年度概览？",
            .japanese: "これらのタスクは3ヶ月以上月のリストにあります — 年の概要に移動しますか？",
            .korean: "이 작업은 3개월 이상 월간 목록에 있었습니다 — 연간 개요로 이동할까요?"
        ],
        "MOVE TO OVERVIEW": [
            .english: "MOVE TO OVERVIEW", .german: "IN ÜBERSICHT VERSCHIEBEN", .french: "DÉPLACER VERS L'APERÇU",
            .spanish: "MOVER A VISTA GENERAL", .portuguese: "MOVER PARA VISÃO GERAL", .italian: "SPOSTA NELLA PANORAMICA",
            .arabic: "نقل إلى النظرة العامة", .chinese: "移至上级概览", .japanese: "概要に移動", .korean: "개요로 이동"
        ],
        "It's %@!": [
            .english: "It's %@!", .german: "Es ist %@!", .french: "Il est %@ !",
            .spanish: "¡Son las %@!", .portuguese: "São %@!", .italian: "Sono le %@!",
            .arabic: "الساعة الآن %@!", .chinese: "现在是 %@！", .japanese: "現在時刻は %@ です！", .korean: "지금은 %@입니다!"
        ],
        "It's a new day – let's get it on!": [
            .english: "It's a new day – let's get it on!",
            .german: "Ein neuer Tag beginnt – packen wir es an!",
            .french: "C'est un nouveau jour – c'est parti !",
            .spanish: "¡Es un nuevo día – vamos con todo!",
            .portuguese: "É um novo dia – vamos nessa!",
            .italian: "È un nuovo giorno – diamoci da fare!",
            .arabic: "يوم جديد – فلنبدأ بنشاط!",
            .chinese: "新的一天开始了 – 让我们全力以赴！",
            .japanese: "新しい1日の始まりです – さあ始めましょう！",
            .korean: "새로운 하루가 시작되었습니다 – 시작해 볼까요!"
        ],
        "Fresh start into the next week – let's do some planning!": [
            .english: "Fresh start into the next week – let's do some planning!",
            .german: "Frischer Start in die neue Woche – lass uns planen!",
            .french: "Nouveau départ pour la semaine – planifions !",
            .spanish: "Comienzo fresco para la semana – ¡a planificar!",
            .portuguese: "Começo fresco para a semana – vamos planejar!",
            .italian: "Nuova settimana – facciamo un po' di pianificazione!",
            .arabic: "بداية أسبوع جديدة – فلنخطط معاً!",
            .chinese: "新的一周全新开始 – 让我们制定计划！",
            .japanese: "新しい週のスタートです – 計画を立てましょう！",
            .korean: "새로운 한 주의 시작입니다 – 계획을 세워볼까요!"
        ],
        "Time to reflect on your yearly goals!": [
            .english: "Time to reflect on your yearly goals!",
            .german: "Zeit, über deine Jahresziele nachzudenken!",
            .french: "Il est temps de réfléchir à vos objectifs annuels !",
            .spanish: "¡Momento de reflexionar sobre tus objetivos anuales!",
            .portuguese: "Hora de refletir sobre suas metas anuais!",
            .italian: "È tempo di riflettere sui tuoi obiettivi annuali!",
            .arabic: "حان الوقت للتفكير في أهدافك السنوية!",
            .chinese: "是时候回顾您的年度目标了！",
            .japanese: "年間目標を振り返る時間です！",
            .korean: "연간 목표를 돌아볼 시간입니다!"
        ],
        "Happy New Year!": [
            .english: "Happy New Year!", .german: "Frohes neues Jahr!", .french: "Bonne année !",
            .spanish: "¡Feliz Año Nuevo!", .portuguese: "Feliz Ano Novo!", .italian: "Buon Anno!",
            .arabic: "سنة جديدة سعيدة!", .chinese: "新年快乐！", .japanese: "あけましておめでとうございます！", .korean: "새해 복 많이 받으세요!"
        ],
        "How shall we start today? Pick tasks from your 1 Day list and habits to begin.": [
            .english: "How shall we start today? Pick tasks from your 1 Day list and habits to begin.",
            .german: "Womit wollen wir heute beginnen? Wähle Aufgaben aus deiner 1-Tag-Liste und Gewohnheiten, um zu starten.",
            .french: "Par quoi commençons-nous aujourd'hui ? Choisissez des tâches et habitudes pour démarrer.",
            .spanish: "¿Con qué empezamos hoy? Elige tareas de tu lista de 1 Día y hábitos para comenzar.",
            .portuguese: "Como vamos começar hoje? Escolha tarefas da sua lista de 1 Dia e hábitos para iniciar.",
            .italian: "Da cosa vogliamo iniziare oggi? Scegli compiti e abitudini per partire.",
            .arabic: "بماذا نريد أن نبدأ اليوم؟ اختر مهاماً وعادات للبدء بها.",
            .chinese: "今天从什么开始？从今日列表和习惯中选择来开启这一天。",
            .japanese: "今日は何から始めますか？1日リストや習慣から選んでスタートしましょう。",
            .korean: "오늘 무엇부터 시작할까요? 1일 목록과 습관에서 선택하여 시작해 보세요."
        ],
        "Want to move any of these tasks or habits into your next hour's focus?": [
            .english: "Want to move any of these tasks or habits into your next hour's focus?",
            .german: "Möchtest du Aufgaben oder Gewohnheiten in den Fokus der nächsten Stunde übernehmen?",
            .french: "Voulez-vous déplacer des tâches ou habitudes dans le focus de la prochaine heure ?",
            .spanish: "¿Quieres mover alguna de estas tareas o hábitos al enfoque de la próxima hora?",
            .portuguese: "Deseja mover alguma dessas tarefas ou hábitos para o foco da próxima hora?",
            .italian: "Vuoi spostare queste attività o abitudini nel focus della prossima ora?",
            .arabic: "هل تريد نقل أي من هذه المهام أو العادات إلى تركيز الساعة القادمة؟",
            .chinese: "想要将这些任务或习惯移至下一小时的专注清单中吗？",
            .japanese: "これらのタスクや習慣を次の1時間のフォーカスに移動しますか？",
            .korean: "이 작업이나 습관을 다음 1시간의 집중 목록으로 이동할까요?"
        ],
        "Let's plan the day! What should be your top goals based on what you planned for the week?": [
            .english: "Let's plan the day! What should be your top goals based on what you planned for the week?",
            .german: "Lass uns den Tag planen! Was sind deine wichtigsten Ziele basierend auf deiner Woche?",
            .french: "Planifions la journée ! Quels sont vos objectifs prioritaires pour aujourd'hui ?",
            .spanish: "¡Planifiquemos el día! ¿Cuáles deberían ser tus objetivos principales para hoy?",
            .portuguese: "Vamos planejar o dia! Quais devem ser seus principais objetivos para hoje?",
            .italian: "Pianifichiamo la giornata! Quali dovrebbero essere i tuoi obiettivi principali?",
            .arabic: "فلنخطط لليوم! ما هي أهم أهدافك بناءً على ما خططت له لهذا الأسبوع؟",
            .chinese: "让我们规划今天！根据本周的计划，今天的头等目标是什么？",
            .japanese: "今日の計画を立てましょう！週の計画に基づき、今日の最優先目標は何ですか？",
            .korean: "오늘을 계획해 봅시다! 주간 계획을 바탕으로 오늘의 최우선 목표는 무엇인가요?"
        ],
        "What should be the top goals for the week based on what you planned for the month?": [
            .english: "What should be the top goals for the week based on what you planned for the month?",
            .german: "Was sollen die wichtigsten Ziele für die Woche sein, basierend auf deiner Monatsplanung?",
            .french: "Quels devraient être les objectifs prioritaires de la semaine d'après votre mois ?",
            .spanish: "¿Cuáles deberían ser los objetivos clave de la semana basados en tu mes?",
            .portuguese: "Quais devem ser os principais objetivos da semana com base no seu mês?",
            .italian: "Quali dovrebbero essere gli obiettivi principali della settimana?",
            .arabic: "ما هي الأهداف الرئيسية للأسبوع بناءً على خطتك للشهر؟",
            .chinese: "根据本月的规划，本周的核心目标应该是什么？",
            .japanese: "月の計画に基づき、今週の最優先目標は何ですか？",
            .korean: "월간 계획을 바탕으로 이번 주의 핵심 목표는 무엇인가요?"
        ],
        "What should this month be about? Select items from your 1 Year list to focus on this month.": [
            .english: "What should this month be about? Select items from your 1 Year list to focus on this month.",
            .german: "Worum soll es diesen Monat gehen? Wähle Ziele aus deiner Jahresliste für diesen Monat.",
            .french: "De quoi ce mois sera-t-il fait ? Sélectionnez des éléments de votre liste Année.",
            .spanish: "¿De qué debería tratar este mes? Selecciona elementos de tu lista de 1 Año.",
            .portuguese: "Sobre o que deve ser este mês? Selecione itens da sua lista de 1 Ano.",
            .italian: "Cosa metterai al centro questo mese? Scegli obiettivi dalla lista di 1 Anno.",
            .arabic: "ما هو تركيز هذا الشهر؟ اختر عناصر من قائمة العام للتركيز عليها.",
            .chinese: "这个月的重点是什么？从年度列表中选择本月的专注目标。",
            .japanese: "今月は何にフォーカスしますか？年間リストから選択してください。",
            .korean: "이번 달의 중심은 무엇인가요? 1년 목록에서 집중할 항목을 선택하세요."
        ],
        "New year, new you? What should we plan for the year? Take some time to set your goals.": [
            .english: "New year, new you? What should we plan for the year? Take some time to set your goals.",
            .german: "Neues Jahr, neues Glück! Nimm dir etwas Zeit, um deine Jahresziele festzulegen.",
            .french: "Nouvelle année, nouveau départ ! Prenez le temps de définir vos objectifs annuels.",
            .spanish: "¡Año nuevo, vida nueva! Tómate un tiempo para fijar tus metas del año.",
            .portuguese: "Ano novo, vida nova! Reserve um tempo para definir suas metas para o ano.",
            .italian: "Nuovo anno, nuova energia! Prenditi del tempo per fissare i tuoi obiettivi annuali.",
            .arabic: "سنة جديدة، بداية جديدة! خذ بعض الوقت لتحديد أهدافك للعام.",
            .chinese: "新年新气象！花点时间为这一年设定清晰的目标。",
            .japanese: "新しい1年の始まりです！今年の目標をじっくり設定してみましょう。",
            .korean: "새로운 한 해, 새로운 시작! 시간을 갖고 올해의 목표를 세워보세요."
        ],
        "Would you like to transfer these tasks?": [
            .english: "Would you like to transfer these tasks?",
            .german: "Möchtest du diese Aufgaben übertragen?",
            .french: "Souhaitez-vous transférer ces tâches ?",
            .spanish: "¿Deseas transferir estas tareas?",
            .portuguese: "Deseja transferir essas tarefas?",
            .italian: "Vuoi trasferire queste attività?",
            .arabic: "هل ترغب في نقل هذه المهام؟",
            .chinese: "您想要迁移这些任务吗？",
            .japanese: "これらのタスクを移行しますか？",
            .korean: "이 작업을 이동하시겠습니까?"
        ],
        "Move lingering tasks to overview?": [
            .english: "Move lingering tasks to overview?",
            .german: "Verweilende Aufgaben in die Übersicht verschieben?",
            .french: "Déplacer les tâches restantes vers l'aperçu ?",
            .spanish: "¿Mover tareas pendientes a la vista general?",
            .portuguese: "Mover tarefas pendentes para a visão geral?",
            .italian: "Spostare le attività in sospeso nella panoramica?",
            .arabic: "هل تريد نقل المهام العالقة إلى النظرة العامة؟",
            .chinese: "将停留的任务移至概览吗？",
            .japanese: "残っているタスクを概要に移動しますか？",
            .korean: "남아있는 작업을 개요로 이동할까요?"
        ],
        "Add Another Goal": [
            .english: "Add Another Goal", .german: "Weiteres Ziel hinzufügen", .french: "Ajouter un autre objectif",
            .spanish: "Añadir otro objetivo", .portuguese: "Adicionar outra meta", .italian: "Aggiungi un altro obiettivo",
            .arabic: "إضافة هدف آخر", .chinese: "添加另一个目标", .japanese: "別の目標を追加", .korean: "다른 목표 추가"
        ],
        "Goal #%d...": [
            .english: "Goal #%d...", .german: "Ziel #%d...", .french: "Objectif #%d...",
            .spanish: "Objetivo #%d...", .portuguese: "Meta #%d...", .italian: "Obiettivo #%d...",
            .arabic: "الهدف رقم %d...", .chinese: "目标 #%d...", .japanese: "目標 #%d...", .korean: "목표 #%d..."
        ],
        
        // Settings & Preferences
        "SETTINGS": [
            .english: "SETTINGS", .german: "EINSTELLUNGEN", .french: "PARAMÈTRES",
            .spanish: "AJUSTES", .portuguese: "CONFIGURAÇÕES", .italian: "IMPOSTAZIONI",
            .arabic: "الإعدادات", .chinese: "设置", .japanese: "設定", .korean: "설정"
        ],
        "LANGUAGE": [
            .english: "LANGUAGE", .german: "SPRACHE", .french: "LANGUE",
            .spanish: "IDIOMA", .portuguese: "IDIOMA", .italian: "LINGUA",
            .arabic: "اللغة", .chinese: "语言", .japanese: "言語", .korean: "언어"
        ],
        "Settings": [
            .english: "Settings", .german: "Einstellungen", .french: "Paramètres",
            .spanish: "Ajustes", .portuguese: "Configurações", .italian: "Impostazioni",
            .arabic: "الإعدادات", .chinese: "设置", .japanese: "設定", .korean: "설정"
        ],
        "Language": [
            .english: "Language", .german: "Sprache", .french: "Langue",
            .spanish: "Idioma", .portuguese: "Idioma", .italian: "Lingua",
            .arabic: "اللغة", .chinese: "语言", .japanese: "言語", .korean: "언어"
        ],
        "PREFERENCES": [
            .english: "PREFERENCES", .german: "EINSTELLUNGEN", .french: "PRÉFÉRENCES",
            .spanish: "PREFERENCIAS", .portuguese: "PREFERÊNCIAS", .italian: "PREFERENZE",
            .arabic: "التفضيلات", .chinese: "偏好设置", .japanese: "環境設定", .korean: "환경설정"
        ],
        "DISPLAY": [
            .english: "DISPLAY", .german: "ANZEIGE", .french: "AFFICHAGE",
            .spanish: "PANTALLA", .portuguese: "EXIBIÇÃO", .italian: "VISUALIZZAZIONE",
            .arabic: "العرض", .chinese: "显示", .japanese: "表示", .korean: "화면 표시"
        ],
        "Show Habits Bar": [
            .english: "Show Habits Bar", .german: "Gewohnheitenleiste anzeigen", .french: "Afficher la barre d'habitudes",
            .spanish: "Mostrar barra de hábitos", .portuguese: "Mostrar barra de hábitos", .italian: "Mostra barra delle abitudini",
            .arabic: "إظهار شريط العادات", .chinese: "显示习惯栏", .japanese: "習慣バーを表示", .korean: "습관 바 표시"
        ],
        "Search Interval in Spotlight": [
            .english: "Search Interval in Spotlight", .german: "Interval in Spotlight durchsuchen", .french: "Rechercher Interval dans Spotlight",
            .spanish: "Buscar Interval en Spotlight", .portuguese: "Pesquisar Interval no Spotlight", .italian: "Cerca Interval in Spotlight",
            .arabic: "البحث في Interval باستخدام Spotlight", .chinese: "在 Spotlight 中搜索 Interval", .japanese: "SpotlightでIntervalを検索", .korean: "Spotlight에서 Interval 검색"
        ],
        "Sound Effects": [
            .english: "Sound Effects", .german: "Soundeffekte", .french: "Effets sonores",
            .spanish: "Efectos de sonido", .portuguese: "Efeitos sonoros", .italian: "Effetti sonori",
            .arabic: "المؤثرات الصوتية", .chinese: "音效", .japanese: "効果音", .korean: "효과음"
        ],
        "ACCOUNT": [
            .english: "ACCOUNT", .german: "KONTO", .french: "COMPTE",
            .spanish: "CUENTA", .portuguese: "CONTA", .italian: "ACCOUNT",
            .arabic: "الحساب", .chinese: "账户", .japanese: "アカウント", .korean: "계정"
        ],
        "Sign Out": [
            .english: "Sign Out", .german: "Abmelden", .french: "Se déconnecter",
            .spanish: "Cerrar sesión", .portuguese: "Sair", .italian: "Disconnettiti",
            .arabic: "تسجيل الخروج", .chinese: "退出登录", .japanese: "サインアウト", .korean: "로그아웃"
        ],
        "Delete Account": [
            .english: "Delete Account", .german: "Account löschen", .french: "Supprimer le compte",
            .spanish: "Eliminar cuenta", .portuguese: "Excluir conta", .italian: "Elimina account",
            .arabic: "حذف الحساب", .chinese: "删除账户", .japanese: "アカウントを削除", .korean: "계정 삭제"
        ],
        
        // Tooltips & Navigation
        "Switch to Scratchpad Lists": [
            .english: "Switch to Scratchpad Lists", .german: "Zu Notizlisten wechseln", .french: "Passer aux listes de notes",
            .spanish: "Cambiar a listas de notas", .portuguese: "Alternar para listas de notas", .italian: "Passa alle liste di appunti",
            .arabic: "الانتقال إلى قوائم الملاحظات", .chinese: "切换到便签列表", .japanese: "メモリストに切り替え", .korean: "메모 목록으로 전환"
        ],
        "Switch to Interval Tasks": [
            .english: "Switch to Interval Tasks", .german: "Zu Intervall-Aufgaben wechseln", .french: "Passer aux tâches d'intervalle",
            .spanish: "Cambiar a tareas de intervalos", .portuguese: "Alternar para tarefas de intervalo", .italian: "Passa alle attività a intervalli",
            .arabic: "الانتقال إلى مهام الفترات", .chinese: "切换到时间间隔任务", .japanese: "インターバルタスクに切り替え", .korean: "간격 할 일로 전환"
        ],
        "Manual Sync (⌘R)": [
            .english: "Manual Sync (⌘R)", .german: "Manuelle Synchronisation (⌘R)", .french: "Synchronisation manuelle (⌘R)",
            .spanish: "Sincronización manual (⌘R)", .portuguese: "Sincronização manual (⌘R)", .italian: "Sincronizzazione manuale (⌘R)",
            .arabic: "مزامنة يدوية (⌘R)", .chinese: "手动同步 (⌘R)", .japanese: "手動同期 (⌘R)", .korean: "수동 동기화 (⌘R)"
        ],
        "Delete List?": [
            .english: "Delete List?", .german: "Liste löschen?", .french: "Supprimer la liste ?",
            .spanish: "¿Eliminar lista?", .portuguese: "Excluir lista?", .italian: "Eliminare la lista?",
            .arabic: "حذف القائمة؟", .chinese: "删除列表？", .japanese: "リストを削除しますか？", .korean: "목록을 삭제하시겠습니까?"
        ],
        "Delete": [
            .english: "Delete", .german: "Löschen", .french: "Supprimer",
            .spanish: "Eliminar", .portuguese: "Excluir", .italian: "Elimina",
            .arabic: "حذف", .chinese: "删除", .japanese: "削除", .korean: "삭제"
        ],
        "Cancel": [
            .english: "Cancel", .german: "Abbrechen", .french: "Annuler",
            .spanish: "Cancelar", .portuguese: "Cancelar", .italian: "Annulla",
            .arabic: "إلغاء", .chinese: "取消", .japanese: "キャンセル", .korean: "취소"
        ],
        "Delete list message": [
            .english: "Are you sure you want to delete this list and all its items?",
            .german: "Möchtest du diese Liste und alle ihre Einträge wirklich löschen?",
            .french: "Voulez-vous vraiment supprimer cette liste et tous ses éléments ?",
            .spanish: "¿Seguro que quieres eliminar esta lista y todos sus elementos?",
            .portuguese: "Tem certeza de que deseja excluir esta lista e todos os seus itens?",
            .italian: "Sei sicuro di voler eliminare questa lista e tutti i suoi elementi?",
            .arabic: "هل أنت متأكد من رغبتك في حذف هذه القائمة وجميع عناصرها؟",
            .chinese: "确定要删除此列表及其所有事项吗？",
            .japanese: "このリストとすべてのアイテムを削除してもよろしいですか？",
            .korean: "이 목록과 모든 항목을 삭제하시겠습니까?"
        ],
        "Untitled List": [
            .english: "Untitled List", .german: "Unbenannte Liste", .french: "Liste sans titre",
            .spanish: "Lista sin título", .portuguese: "Lista sem título", .italian: "Lista senza titolo",
            .arabic: "قائمة بدون عنوان", .chinese: "无标题列表", .japanese: "無題のリスト", .korean: "제목 없는 목록"
        ],
        "SUPPORT & FEEDBACK": [
            .english: "SUPPORT & FEEDBACK", .german: "SUPPORT & FEEDBACK", .french: "SUPPORT ET RETOURS",
            .spanish: "SOPORTE Y COMENTARIOS", .portuguese: "SUPORTE E FEEDBACK", .italian: "SUPPORTO E FEEDBACK",
            .arabic: "الدعم والملاحظات", .chinese: "支持与反馈", .japanese: "サポートとフィードバック", .korean: "지원 및 피드백"
        ],
        "For feedback, inspiration or help:": [
            .english: "For feedback, inspiration or help:",
            .german: "Für Feedback, Inspiration oder Hilfe:",
            .french: "Pour retours, inspiration ou aide :",
            .spanish: "Para comentarios, inspiración o ayuda:",
            .portuguese: "Para feedback, inspiração ou ajuda:",
            .italian: "Per feedback, ispirazione o aiuto:",
            .arabic: "للملاحظات أو الدعم أو الاقتراحات:",
            .chinese: "获取反馈、灵感或帮助：",
            .japanese: "フィードバック、ご提案、サポート：",
            .korean: "피드백, 아이디어 또는 도움말:"
        ],
        "For feedback, inspiration or help contact:": [
            .english: "For feedback, inspiration or help contact:",
            .german: "Für Feedback, Inspiration oder Hilfe wende dich an:",
            .french: "Pour des retours, de l'inspiration ou de l'aide :",
            .spanish: "Para comentarios, inspiración o ayuda contacta con:",
            .portuguese: "Para feedback, inspiração ou ajuda entre em contato:",
            .italian: "Per feedback, ispirazione o supporto contatta:",
            .arabic: "للملاحظات أو الدعم أو المساعدة:",
            .chinese: "如需反馈、灵感或帮助请联系：",
            .japanese: "ご意見、ご要望、お問い合わせ：",
            .korean: "피드백, 문의 및 지원 연락처:"
        ],
        "Donations & Support:": [
            .english: "Donations & Support:",
            .german: "Spenden & Unterstützung:",
            .french: "Dons et soutien :",
            .spanish: "Donaciones y soporte:",
            .portuguese: "Doações e suporte:",
            .italian: "Donazioni e supporto:",
            .arabic: "التبرعات والدعم:",
            .chinese: "赞助与支持：",
            .japanese: "寄付とサポート：",
            .korean: "후원 및 지원:"
        ],
        "HABITS": [
            .english: "HABITS", .german: "GEWOHNHEITEN", .french: "HABITUDES",
            .spanish: "HÁBITOS", .portuguese: "HÁBITOS", .italian: "ABITUDINI",
            .arabic: "العادات", .chinese: "习惯", .japanese: "習慣", .korean: "습관"
        ],
        "New habit...": [
            .english: "New habit...", .german: "Neue Gewohnheit...", .french: "Nouvelle habitude...",
            .spanish: "Nuevo hábito...", .portuguese: "Novo hábito...", .italian: "Nuova abitudine...",
            .arabic: "عادة جديدة...", .chinese: "新习惯...", .japanese: "新しい習慣...", .korean: "새 습관..."
        ],
        
        // Search
        "SEARCH": [
            .english: "SEARCH", .german: "SUCHE", .french: "RECHERCHE",
            .spanish: "BÚSQUEDA", .portuguese: "BUSCA", .italian: "RICERCA",
            .arabic: "بحث", .chinese: "搜索", .japanese: "検索", .korean: "검색"
        ],
        "TASKS": [
            .english: "TASKS", .german: "AUFGABEN", .french: "TÂCHES",
            .spanish: "TAREAS", .portuguese: "TAREFAS", .italian: "ATTIVITÀ",
            .arabic: "المهام", .chinese: "任务", .japanese: "タスク", .korean: "할 일"
        ],
        "Search...": [
            .english: "Search...", .german: "Suchen...", .french: "Rechercher...",
            .spanish: "Buscar...", .portuguese: "Buscar...", .italian: "Cerca...",
            .arabic: "بحث...", .chinese: "搜索...", .japanese: "検索...", .korean: "검색..."
        ],
        "Search tasks, habits, lists...": [
            .english: "Search tasks, habits, lists...",
            .german: "Aufgaben, Gewohnheiten und Listen durchsuchen...",
            .french: "Rechercher tâches, habitudes, listes...",
            .spanish: "Buscar tareas, hábitos, listas...",
            .portuguese: "Buscar tarefas, hábitos, listas...",
            .italian: "Cerca attività, abitudini, liste...",
            .arabic: "البحث في المهام والعادات والقوائم...",
            .chinese: "搜索任务、习惯、列表...",
            .japanese: "タスク、習慣、リストを検索...",
            .korean: "할 일, 습관, 목록 검색..."
        ],
        "No results found": [
            .english: "No results found",
            .german: "Keine Ergebnisse gefunden",
            .french: "Aucun résultat trouvé",
            .spanish: "No se encontraron resultados",
            .portuguese: "Nenhum resultado encontrado",
            .italian: "Nessun risultato trovato",
            .arabic: "لم يتم العثور على نتائج",
            .chinese: "未找到相关结果",
            .japanese: "結果が見つかりませんでした",
            .korean: "검색 결과가 없습니다"
        ],
        "Type to search across all intervals, habits & lists": [
            .english: "Type to search across all intervals, habits & lists",
            .german: "Tippen, um alle Intervalle, Gewohnheiten und Listen zu durchsuchen",
            .french: "Tapez pour rechercher dans tous les intervalles, habitudes et listes",
            .spanish: "Escribe para buscar en todos los intervalos, hábitos y listas",
            .portuguese: "Digite para pesquisar em todos os intervalos, hábitos e listas",
            .italian: "Digita per cercare in tutti gli intervalli, abitudini e liste",
            .arabic: "اكتب للبحث في جميع الفترات والعادات والقوائم",
            .chinese: "输入以搜索所有时间段、习惯和列表",
            .japanese: "入力してすべてのインターバル、習慣、リストを検索",
            .korean: "모든 간격, 습관 및 목록을 검색하려면 입력하세요"
        ],
        
        // List Sharing
        "Share List": [
            .english: "Share List", .german: "Liste teilen", .french: "Partager la liste",
            .spanish: "Compartir lista", .portuguese: "Compartilhar lista", .italian: "Condividi lista",
            .arabic: "مشاركة القائمة", .chinese: "共享列表", .japanese: "リストを共有", .korean: "목록 공유"
        ],
        "Share": [
            .english: "Share", .german: "Teilen", .french: "Partager",
            .spanish: "Compartir", .portuguese: "Compartilhar", .italian: "Condividi",
            .arabic: "مشاركة", .chinese: "共享", .japanese: "共有", .korean: "공유"
        ],
        "Enter email address...": [
            .english: "Enter email address...", .german: "E-Mail-Adresse eingeben...", .french: "Entrez l'adresse e-mail...",
            .spanish: "Introduce el correo electrónico...", .portuguese: "Digite o endereço de e-mail...", .italian: "Inserisci l'indirizzo email...",
            .arabic: "أدخل عنوان البريد الإلكتروني...", .chinese: "输入邮箱地址...", .japanese: "メールアドレスを入力...", .korean: "이메일 주소 입력..."
        ],
        "Invite": [
            .english: "Invite", .german: "Einladen", .french: "Inviter",
            .spanish: "Invitar", .portuguese: "Convidar", .italian: "Invita",
            .arabic: "دعوة", .chinese: "邀请", .japanese: "招待", .korean: "초대"
        ],
        "Owner": [
            .english: "Owner", .german: "Eigentümer", .french: "Propriétaire",
            .spanish: "Propietario", .portuguese: "Proprietário", .italian: "Proprietario",
            .arabic: "المالك", .chinese: "所有者", .japanese: "オーナー", .korean: "소유자"
        ],
        "Member": [
            .english: "Member", .german: "Mitglied", .french: "Membre",
            .spanish: "Miembro", .portuguese: "Membro", .italian: "Membro",
            .arabic: "عضو", .chinese: "成员", .japanese: "メンバー", .korean: "멤버"
        ],
        "Remove": [
            .english: "Remove", .german: "Entfernen", .french: "Supprimer",
            .spanish: "Eliminar", .portuguese: "Remover", .italian: "Rimuovi",
            .arabic: "إزالة", .chinese: "移除", .japanese: "削除", .korean: "제거"
        ],
        "Leave List": [
            .english: "Leave List", .german: "Liste verlassen", .french: "Quitter la liste",
            .spanish: "Salir de la lista", .portuguese: "Sair da lista", .italian: "Lascia lista",
            .arabic: "مغادرة القائمة", .chinese: "离开列表", .japanese: "リストから退出", .korean: "목록에서 나가기"
        ],
        "Shared": [
            .english: "Shared", .german: "Geteilt", .french: "Partagé",
            .spanish: "Compartido", .portuguese: "Compartilhado", .italian: "Condiviso",
            .arabic: "مشترك", .chinese: "已共享", .japanese: "共有中", .korean: "공유됨"
        ],
        "MEMBERS": [
            .english: "MEMBERS", .german: "MITGLIEDER", .french: "MEMBRES",
            .spanish: "MIEMBROS", .portuguese: "MEMBROS", .italian: "MEMBRI",
            .arabic: "الأعضاء", .chinese: "成员", .japanese: "メンバー", .korean: "멤버"
        ],
        "No collaborators yet": [
            .english: "No collaborators yet", .german: "Noch keine Mitglieder", .french: "Aucun collaborateur pour l'instant",
            .spanish: "Aún no hay colaboradores", .portuguese: "Nenhum colaborador ainda", .italian: "Ancora nessun collaboratore",
            .arabic: "لا يوجد أعضاء بعد", .chinese: "暂无协作者", .japanese: "共同作業者はまだいません", .korean: "아직 협업자가 없습니다"
        ],
        "Invalid email address": [
            .english: "Invalid email address", .german: "Ungültige E-Mail-Adresse", .french: "Adresse e-mail invalide",
            .spanish: "Dirección de correo inválida", .portuguese: "Endereço de e-mail inválido", .italian: "Indirizzo email non valido",
            .arabic: "عنوان بريد إلكتروني غير صالح", .chinese: "无效的邮箱地址", .japanese: "無効なメールアドレス", .korean: "유효하지 않은 이메일 주소"
        ],
        "Already have an account?": [
            .english: "Already have an account?", .german: "Bereits ein Konto?", .french: "Vous avez déjà un compte ?",
            .spanish: "¿Ya tienes una cuenta?", .portuguese: "Já tem uma conta?", .italian: "Hai già un account?",
            .arabic: "هل لديك حساب بالفعل؟", .chinese: "已有账号？", .japanese: "すでにアカウントをお持ちですか？", .korean: "이미 계정이 있으신가요?"
        ],
        "Sign In": [
            .english: "Sign In", .german: "Anmelden", .french: "Se connecter",
            .spanish: "Iniciar sesión", .portuguese: "Entrar", .italian: "Accedi",
            .arabic: "تسجيل الدخول", .chinese: "登录", .japanese: "サインイン", .korean: "로그인"
        ],
        "No account?": [
            .english: "No account?", .german: "Noch kein Konto?", .french: "Pas de compte ?",
            .spanish: "¿No tienes cuenta?", .portuguese: "Não tem conta?", .italian: "Non hai un account?",
            .arabic: "ليس لديك حساب؟", .chinese: "没有账号？", .japanese: "アカウントをお持ちでないですか？", .korean: "계정이 없으신가요?"
        ],
        "Register": [
            .english: "Register", .german: "Registrieren", .french: "S'inscrire",
            .spanish: "Registrarse", .portuguese: "Registrar", .italian: "Registrati",
            .arabic: "تسجيل", .chinese: "注册", .japanese: "登録", .korean: "회원가입"
        ],
        "Shared List": [
            .english: "Shared List", .german: "Geteilte Liste", .french: "Liste partagée",
            .spanish: "Lista compartida", .portuguese: "Lista compartilhada", .italian: "Lista condivisa",
            .arabic: "قائمة مشتركة", .chinese: "共享列表", .japanese: "共有リスト", .korean: "공유된 목록"
        ],
        "Failed to leave list": [
            .english: "Failed to leave list", .german: "Liste konnte nicht verlassen werden", .french: "Impossible de quitter la liste",
            .spanish: "Error al salir de la lista", .portuguese: "Falha ao sair da lista", .italian: "Impossibile lasciare la lista",
            .arabic: "فشل في مغادرة القائمة", .chinese: "退出列表失败", .japanese: "リストからの退出に失敗しました", .korean: "목록 나가기에 실패했습니다"
        ],
        "Forgot password?": [
            .english: "Forgot password?", .german: "Passwort vergessen?", .french: "Mot de passe oublié ?",
            .spanish: "¿Olvidaste tu contraseña?", .portuguese: "Esqueceu a senha?", .italian: "Password dimenticata?",
            .arabic: "هل نسيت كلمة المرور؟", .chinese: "忘记密码？", .japanese: "パスワードをお忘れですか？", .korean: "비밀번호를 잊으셨나요?"
        ],
        "Reset your password": [
            .english: "Reset your password", .german: "Passwort zurücksetzen", .french: "Réinitialiser le mot de passe",
            .spanish: "Restablecer contraseña", .portuguese: "Redefinir senha", .italian: "Reimposta la password",
            .arabic: "إعادة تعيين كلمة المرور", .chinese: "重置密码", .japanese: "パスワードを再設定", .korean: "비밀번호 재설정"
        ],
        "Enter your email to receive a recovery link": [
            .english: "Enter your email to receive a recovery link", .german: "Gib deine E-Mail ein, um einen Link zu erhalten", .french: "Entrez votre e-mail pour recevoir un lien",
            .spanish: "Introduce tu correo para recibir un enlace", .portuguese: "Digite seu e-mail para receber um link", .italian: "Inserisci la tua email per ricevere un link",
            .arabic: "أدخل بريدك الإلكتروني لتلقي رابط الاسترداد", .chinese: "输入邮箱以接收重置链接", .japanese: "メールアドレスを入力して再設定リンクを受信", .korean: "복구 링크를 받을 이메일을 입력하세요"
        ],
        "SEND RESET LINK": [
            .english: "SEND RESET LINK", .german: "LINK SENDEN", .french: "ENVOYER LE LIEN",
            .spanish: "ENVIAR ENLACE", .portuguese: "ENVIAR LINK", .italian: "INVIA LINK",
            .arabic: "إرسال الرابط", .chinese: "发送重置链接", .japanese: "再設定リンクを送信", .korean: "재설정 링크 보내기"
        ],
        "Password reset link sent! Check your inbox.": [
            .english: "Password reset link sent! Check your inbox.", .german: "Reset-Link gesendet! Prüfe dein Postfach.", .french: "Lien envoyé ! Vérifiez votre boîte de réception.",
            .spanish: "¡Enlace enviado! Revisa tu bandeja de entrada.", .portuguese: "Link enviado! Verifique sua caixa de entrada.", .italian: "Link inviato! Controlla la tua casella di posta.",
            .arabic: "تم إرسال الرابط! تحقق من بريدك الوارد.", .chinese: "重置链接已发送！请查看您的收件箱。", .japanese: "リンクを送信しました！受信トレイを確認してください。", .korean: "재설정 링크가 전송되었습니다! 받은편지함을 확인하세요."
        ],
        "Back to Sign In": [
            .english: "Back to Sign In", .german: "Zurück zur Anmeldung", .french: "Retour à la connexion",
            .spanish: "Volver a iniciar sesión", .portuguese: "Voltar para o login", .italian: "Torna ad accedi",
            .arabic: "العودة لتسجيل الدخول", .chinese: "返回登录", .japanese: "サインインに戻る", .korean: "로그인으로 돌아가기"
        ],
        "Sign in to sync your devices": [
            .english: "Sign in to sync your devices", .german: "Anmelden, um deine Geräte zu synchronisieren",
            .french: "Connectez-vous pour synchroniser vos appareils", .spanish: "Inicia sesión para sincronizar tus dispositivos",
            .portuguese: "Inicie sessão para sincronizar os seus dispositivos", .italian: "Accedi per sincronizzare i tuoi dispositivi",
            .arabic: "سجّل الدخول لمزامنة أجهزتك", .chinese: "登录以同步你的设备",
            .japanese: "ログインしてデバイスを同期", .korean: "로그인하여 기기를 동기화하세요"
        ],
        "Create your account": [
            .english: "Create your account", .german: "Erstelle dein Konto", .french: "Créez votre compte",
            .spanish: "Crea tu cuenta", .portuguese: "Crie a sua conta", .italian: "Crea il tuo account",
            .arabic: "أنشئ حسابك", .chinese: "创建你的账户", .japanese: "アカウントを作成", .korean: "계정 만들기"
        ],
        "SIGN IN": [
            .english: "SIGN IN", .german: "ANMELDEN", .french: "SE CONNECTER", .spanish: "INICIAR SESIÓN",
            .portuguese: "INICIAR SESSÃO", .italian: "ACCEDI", .arabic: "تسجيل الدخول", .chinese: "登录",
            .japanese: "サインイン", .korean: "로그인"
        ],
        "REGISTER": [
            .english: "REGISTER", .german: "REGISTRIEREN", .french: "S’INSCRIRE", .spanish: "REGISTRARSE",
            .portuguese: "REGISTAR", .italian: "REGISTRATI", .arabic: "إنشاء حساب", .chinese: "注册",
            .japanese: "登録", .korean: "가입"
        ],
        "Type your account email to confirm": [
            .english: "Type your account email to confirm", .german: "Gib zur Bestätigung deine Konto-E-Mail ein",
            .french: "Saisissez l’adresse e-mail de votre compte pour confirmer", .spanish: "Escribe el correo de tu cuenta para confirmar",
            .portuguese: "Introduza o e-mail da sua conta para confirmar", .italian: "Digita l’e-mail del tuo account per confermare",
            .arabic: "اكتب بريد حسابك الإلكتروني للتأكيد", .chinese: "输入账户邮箱以确认",
            .japanese: "確認のためアカウントのメールアドレスを入力", .korean: "확인하려면 계정 이메일을 입력하세요"
        ],
        "Account email": [
            .english: "Account email", .german: "Konto-E-Mail", .french: "E-mail du compte", .spanish: "Correo de la cuenta",
            .portuguese: "E-mail da conta", .italian: "E-mail dell’account", .arabic: "بريد الحساب", .chinese: "账户邮箱",
            .japanese: "アカウントのメールアドレス", .korean: "계정 이메일"
        ],
        "Remove collaborator?": [
            .english: "Remove collaborator?", .german: "Mitarbeiter entfernen?", .french: "Supprimer le collaborateur ?",
            .spanish: "¿Quitar colaborador?", .portuguese: "Remover colaborador?", .italian: "Rimuovere collaboratore?",
            .arabic: "إزالة المتعاون؟", .chinese: "移除协作者？", .japanese: "共同編集者を削除しますか？", .korean: "공동 작업자를 제거할까요?"
        ],
        "This person will lose access to the shared list.": [
            .english: "This person will lose access to the shared list.", .german: "Diese Person verliert den Zugriff auf die geteilte Liste.",
            .french: "Cette personne n’aura plus accès à la liste partagée.", .spanish: "Esta persona perderá el acceso a la lista compartida.",
            .portuguese: "Esta pessoa perderá o acesso à lista partilhada.", .italian: "Questa persona perderà l’accesso alla lista condivisa.",
            .arabic: "سيفقد هذا الشخص الوصول إلى القائمة المشتركة.", .chinese: "此人将失去共享列表的访问权限。",
            .japanese: "このユーザーは共有リストにアクセスできなくなります。", .korean: "이 사용자는 공유 목록에 더 이상 접근할 수 없습니다."
        ],
        "Leave shared list?": [
            .english: "Leave shared list?", .german: "Geteilte Liste verlassen?", .french: "Quitter la liste partagée ?",
            .spanish: "¿Salir de la lista compartida?", .portuguese: "Sair da lista partilhada?", .italian: "Lasciare la lista condivisa?",
            .arabic: "مغادرة القائمة المشتركة؟", .chinese: "要离开共享列表吗？", .japanese: "共有リストから退出しますか？", .korean: "공유 목록을 나갈까요?"
        ],
        "You will lose access to this shared list.": [
            .english: "You will lose access to this shared list.", .german: "Du verlierst den Zugriff auf diese geteilte Liste.",
            .french: "Vous perdrez l’accès à cette liste partagée.", .spanish: "Perderás el acceso a esta lista compartida.",
            .portuguese: "Perderá o acesso a esta lista partilhada.", .italian: "Perderai l’accesso a questa lista condivisa.",
            .arabic: "ستفقد الوصول إلى هذه القائمة المشتركة.", .chinese: "你将失去对此共享列表的访问权限。",
            .japanese: "この共有リストにアクセスできなくなります。", .korean: "이 공유 목록에 더 이상 접근할 수 없습니다."
        ],
        "This account no longer exists.": [
            .english: "This account no longer exists.", .german: "Dieses Konto existiert nicht mehr.", .french: "Ce compte n’existe plus.",
            .spanish: "Esta cuenta ya no existe.", .portuguese: "Esta conta já não existe.", .italian: "Questo account non esiste più.",
            .arabic: "لم يعد هذا الحساب موجوداً.", .chinese: "此账户已不存在。", .japanese: "このアカウントは存在しません。", .korean: "이 계정은 더 이상 존재하지 않습니다."
        ],
        "Unsaved changes are safe on this device. Connect to the internet so they can sync before signing out.": [
            .english: "Unsaved changes are safe on this device. Connect to the internet so they can sync before signing out.",
            .german: "Nicht synchronisierte Änderungen sind auf diesem Gerät sicher. Stelle eine Internetverbindung her, damit sie vor dem Abmelden synchronisiert werden können.",
            .french: "Les modifications non synchronisées sont conservées sur cet appareil. Connectez-vous à Internet pour les synchroniser avant de vous déconnecter.",
            .spanish: "Los cambios sin sincronizar están a salvo en este dispositivo. Conéctate a Internet para sincronizarlos antes de cerrar sesión.",
            .portuguese: "As alterações não sincronizadas estão seguras neste dispositivo. Ligue-se à Internet para as sincronizar antes de terminar sessão.",
            .italian: "Le modifiche non sincronizzate sono al sicuro su questo dispositivo. Connettiti a Internet per sincronizzarle prima di disconnetterti.",
            .arabic: "التغييرات غير المتزامنة آمنة على هذا الجهاز. اتصل بالإنترنت لمزامنتها قبل تسجيل الخروج.",
            .chinese: "未同步的更改已安全保存在此设备上。请连接互联网，在退出登录前完成同步。",
            .japanese: "同期されていない変更はこのデバイスに安全に保存されています。ログアウトする前にインターネットへ接続して同期してください。",
            .korean: "동기화되지 않은 변경 사항은 이 기기에 안전하게 저장되어 있습니다. 로그아웃하기 전에 인터넷에 연결하여 동기화하세요."
        ],
        "Sign out paused": [
            .english: "Sign out paused", .german: "Abmeldung angehalten", .french: "Déconnexion interrompue",
            .spanish: "Cierre de sesión en pausa", .portuguese: "Terminar sessão em pausa", .italian: "Disconnessione in pausa",
            .arabic: "تم إيقاف تسجيل الخروج مؤقتاً", .chinese: "退出登录已暂停", .japanese: "ログアウトを一時停止しました", .korean: "로그아웃이 일시 중지됨"
        ],
        "Your changes are safe on this device. Let sync finish, then try signing out again.": [
            .english: "Your changes are safe on this device. Let sync finish, then try signing out again.",
            .german: "Deine Änderungen sind auf diesem Gerät sicher. Warte, bis die Synchronisierung abgeschlossen ist, und versuche es erneut.",
            .french: "Vos modifications sont conservées sur cet appareil. Attendez la fin de la synchronisation, puis réessayez de vous déconnecter.",
            .spanish: "Tus cambios están a salvo en este dispositivo. Espera a que termine la sincronización y vuelve a cerrar sesión.",
            .portuguese: "As suas alterações estão seguras neste dispositivo. Aguarde a sincronização e tente terminar sessão novamente.",
            .italian: "Le modifiche sono al sicuro su questo dispositivo. Attendi la sincronizzazione, poi riprova a disconnetterti.",
            .arabic: "تغييراتك محفوظة على هذا الجهاز. انتظر اكتمال المزامنة ثم حاول تسجيل الخروج مجدداً.",
            .chinese: "你的更改已安全保存在此设备上。等待同步完成后再尝试退出登录。",
            .japanese: "変更はこのデバイスに安全に保存されています。同期が完了してからもう一度ログアウトしてください。",
            .korean: "변경 사항은 이 기기에 안전하게 저장되어 있습니다. 동기화가 끝난 후 다시 로그아웃하세요."
        ],
        "Your changes are safe on this device. Connect to the internet and try signing out again after they sync.": [
            .english: "Your changes are safe on this device. Connect to the internet and try signing out again after they sync.",
            .german: "Deine Änderungen sind auf diesem Gerät sicher. Stelle eine Internetverbindung her und melde dich nach der Synchronisierung erneut ab.",
            .french: "Vos modifications sont conservées sur cet appareil. Reconnectez-vous à Internet, puis réessayez après la synchronisation.",
            .spanish: "Tus cambios están a salvo en este dispositivo. Conéctate a Internet y vuelve a cerrar sesión cuando se sincronicen.",
            .portuguese: "As suas alterações estão seguras neste dispositivo. Ligue-se à Internet e tente terminar sessão após a sincronização.",
            .italian: "Le modifiche sono al sicuro su questo dispositivo. Connettiti a Internet e riprova dopo la sincronizzazione.",
            .arabic: "تغييراتك محفوظة على هذا الجهاز. اتصل بالإنترنت وحاول تسجيل الخروج بعد مزامنتها.",
            .chinese: "你的更改已安全保存在此设备上。连接互联网，等待同步后再退出登录。",
            .japanese: "変更はこのデバイスに安全に保存されています。インターネットに接続し、同期後にもう一度ログアウトしてください。",
            .korean: "변경 사항은 이 기기에 안전하게 저장되어 있습니다. 인터넷에 연결하고 동기화한 후 다시 로그아웃하세요."
        ],
        "Your changes are safe on this device. Please try signing out again.": [
            .english: "Your changes are safe on this device. Please try signing out again.",
            .german: "Deine Änderungen sind auf diesem Gerät sicher. Versuche die Abmeldung erneut.",
            .french: "Vos modifications sont conservées sur cet appareil. Réessayez de vous déconnecter.",
            .spanish: "Tus cambios están a salvo en este dispositivo. Vuelve a intentar cerrar sesión.",
            .portuguese: "As suas alterações estão seguras neste dispositivo. Tente terminar sessão novamente.",
            .italian: "Le modifiche sono al sicuro su questo dispositivo. Riprova a disconnetterti.",
            .arabic: "تغييراتك محفوظة على هذا الجهاز. حاول تسجيل الخروج مجدداً.",
            .chinese: "你的更改已安全保存在此设备上。请再次尝试退出登录。",
            .japanese: "変更はこのデバイスに安全に保存されています。もう一度ログアウトしてください。",
            .korean: "변경 사항은 이 기기에 안전하게 저장되어 있습니다. 다시 로그아웃하세요."
        ],
        "Password must be at least 6 characters": [
            .english: "Password must be at least 6 characters", .german: "Passwort muss mindestens 6 Zeichen lang sein", .french: "Le mot de passe doit comporter au moins 6 caractères",
            .spanish: "La contraseña debe tener al menos 6 caracteres", .portuguese: "A senha deve ter pelo menos 6 caracteres", .italian: "La password deve contenere almeno 6 caratteri",
            .arabic: "يجب أن تتكون كلمة المرور من 6 أحرف على الأقل", .chinese: "密码长度至少为 6 个字符", .japanese: "パスワードは6文字以上である必要があります", .korean: "비밀번호는 6자 이상이어야 합니다"
        ],
        "Set New Password": [
            .english: "Set New Password", .german: "Neues Passwort festlegen", .french: "Définir un nouveau mot de passe",
            .spanish: "Establecer nueva contraseña", .portuguese: "Definir nova senha", .italian: "Imposta nuova password",
            .arabic: "تعيين كلمة مرور جديدة", .chinese: "设置新密码", .japanese: "新しいパスワードを設定", .korean: "새 비밀번호 설정"
        ],
        "Enter your new password below": [
            .english: "Enter your new password below", .german: "Gib dein neues Passwort unten ein", .french: "Entrez votre nouveau mot de passe ci-dessous",
            .spanish: "Introduce tu nueva contraseña abajo", .portuguese: "Digite sua nova senha abaixo", .italian: "Inserisci la tua nuova password qui sotto",
            .arabic: "أدخل كلمة المرور الجديدة أدناه", .chinese: "在下方输入您的新密码", .japanese: "以下に新しいパスワードを入力してください", .korean: "아래에 새 비밀번호를 입력하세요"
        ],
        "SAVE NEW PASSWORD": [
            .english: "SAVE NEW PASSWORD", .german: "NEUES PASSWORT SPEICHERN", .french: "ENREGISTRER LE MOT DE PASSE",
            .spanish: "GUARDAR NUEVA CONTRASEÑA", .portuguese: "SALVAR NOVA SENHA", .italian: "SALVA NUOVA PASSWORD",
            .arabic: "حفظ كلمة المرور الجديدة", .chinese: "保存新密码", .japanese: "新しいパスワードを保存", .korean: "새 비밀번호 저장"
        ],
        "Password updated successfully!": [
            .english: "Password updated successfully!", .german: "Passwort erfolgreich aktualisiert!", .french: "Mot de passe mis à jour avec succès !",
            .spanish: "¡Contraseña actualizada con éxito!", .portuguese: "Senha atualizada com sucesso!", .italian: "Password aggiornata con successo!",
            .arabic: "تم تحديث كلمة المرور بنجاح!", .chinese: "密码更新成功！", .japanese: "パスワードが正常に更新されました！", .korean: "비밀번호가 성공적으로 업데이트되었습니다!"
        ],
        "Passwords do not match": [
            .english: "Passwords do not match", .german: "Passwörter stimmen nicht überein", .french: "Les mots de passe ne correspondent pas",
            .spanish: "Las contraseñas no coinciden", .portuguese: "As senhas não coincidem", .italian: "Le password non corrispondono",
            .arabic: "كلمات المرور غير متطابقة", .chinese: "两次输入的密码不一致", .japanese: "パスワードが一致しません", .korean: "비밀번호가 일치하지 않습니다"
        ],
        "New Password": [
            .english: "New Password", .german: "Neues Passwort", .french: "Nouveau mot de passe",
            .spanish: "Nueva contraseña", .portuguese: "Nova senha", .italian: "Nuova password",
            .arabic: "كلمة المرور الجديدة", .chinese: "新密码", .japanese: "新しいパスワード", .korean: "새 비밀번호"
        ],
        "Confirm Password": [
            .english: "Confirm Password", .german: "Passwort bestätigen", .french: "Confirmer le mot de passe",
            .spanish: "Confirmar contraseña", .portuguese: "Confirmar senha", .italian: "Conferma password",
            .arabic: "تأكيد كلمة المرور", .chinese: "确认密码", .japanese: "パスワードの確認", .korean: "비밀번호 확인"
        ],
        "New password must be different from the old password": [
            .english: "New password must be different from the old password",
            .german: "Das neue Passwort muss sich vom alten Passwort unterscheiden",
            .french: "Le nouveau mot de passe doit être différent de l'ancien",
            .spanish: "La nueva contraseña debe ser diferente de la anterior",
            .portuguese: "A nova senha deve ser diferente da antiga",
            .italian: "La nuova password deve essere diversa da quella precedente",
            .arabic: "يجب أن تكون كلمة المرور الجديدة مختلفة عن القديمة",
            .chinese: "新密码必须与旧密码不同",
            .japanese: "新しいパスワードは古いパスワードと異なる必要があります",
            .korean: "새 비밀번호는 이전 비밀번호와 달라야 합니다"
        ],
        "SOUND LABORATORY": [
            .english: "SOUND LABORATORY", .german: "SOUND-LABOR", .french: "LABORATOIRE SONORE",
            .spanish: "LABORATORIO DE SONIDO", .portuguese: "LABORATÓRIO DE SOM", .italian: "LABORATORIO SUONI",
            .arabic: "مختبر الصوت", .chinese: "声音实验室", .japanese: "サウンドラボ", .korean: "사운드 실험실"
        ],
        "TASK COMPLETION": [
            .english: "TASK COMPLETION", .german: "AUFGABE ERLEDIGEN", .french: "TÂCHE TERMINÉE",
            .spanish: "TAREA COMPLETADA", .portuguese: "TAREFA CONCLUÍDA", .italian: "COMPITO COMPLETATO",
            .arabic: "إتمام المهمة", .chinese: "完成任务", .japanese: "タスク完了", .korean: "작업 완료"
        ],
        "TASK DELETION": [
            .english: "TASK DELETION", .german: "AUFGABE LÖSCHEN", .french: "SUPPRESSION DE TÂCHE",
            .spanish: "ELIMINAR TAREA", .portuguese: "EXCLUIR TAREFA", .italian: "ELIMINAZIONE COMPITO",
            .arabic: "حذف المهمة", .chinese: "删除任务", .japanese: "タスク削除", .korean: "작업 삭제"
        ],
        "TRANSFER & MOVE": [
            .english: "TRANSFER & MOVE", .german: "VERSCHIEBEN & TRANSFER", .french: "TRANSFÉRER & DÉPLACER",
            .spanish: "TRANSFERIR Y MOVER", .portuguese: "TRANSFERIR E MOVER", .italian: "TRASFERISCI E SPOSTA",
            .arabic: "نقل وتحريك", .chinese: "转移与移动", .japanese: "転送と移動", .korean: "전송 및 이동"
        ],
        "RESTORE & UNDO": [
            .english: "RESTORE & UNDO", .german: "WIEDERHERSTELLEN & RÜCKGÄNGIG", .french: "RESTAURER & ANNULER",
            .spanish: "RESTAURAR Y DESHACER", .portuguese: "RESTAURAR E DESFAZER", .italian: "RIPRISTINA E ANNULLA",
            .arabic: "استعادة وتراجع", .chinese: "恢复与撤销", .japanese: "復元と元に戻す", .korean: "복원 및 실행 취소"
        ],
        "TRANSITIONS & MIGRATION": [
            .english: "TRANSITIONS & MIGRATION", .german: "ÜBERGÄNGE & MIGRATION", .french: "TRANSITIONS & MIGRATION",
            .spanish: "TRANSICIONES Y MIGRACIÓN", .portuguese: "TRANSIÇÕES E MIGRAÇÃO", .italian: "TRANSIZIONI E MIGRAZIONE",
            .arabic: "الانتقالات والترحيل", .chinese: "转换与迁移", .japanese: "遷移と移行", .korean: "전환 및 마이그레이션"
        ],
        "HABIT CHECK": [
            .english: "HABIT CHECK", .german: "GEWOHNHEITEN", .french: "HABITUDE",
            .spanish: "HÁBITO", .portuguese: "HÁBITO", .italian: "ABITUDINE",
            .arabic: "العادة", .chinese: "习惯打卡", .japanese: "習慣チェック", .korean: "습관 체크"
        ],
        "Pencil Stroke": [
            .english: "Pencil Stroke", .german: "Bleistift", .french: "Crayon",
            .spanish: "Trazo de lápiz", .portuguese: "Traço de lápis", .italian: "Tratto di matita",
            .arabic: "ضربة قلم", .chinese: "铅笔划线", .japanese: "鉛筆ストローク", .korean: "연필 스트로크"
        ],
        "Wood Switch": [
            .english: "Wood Switch", .german: "Holz-Klick", .french: "Clic bois",
            .spanish: "Clic de madera", .portuguese: "Clique de madeira", .italian: "Clic in legno",
            .arabic: "نقرة خشبية", .chinese: "木质微动", .japanese: "ウッドスイッチ", .korean: "우드 스위치"
        ],
        "Crystal Ding": [
            .english: "Crystal Ding", .german: "Kristallglas", .french: "Teint de cristal",
            .spanish: "Timbre de cristal", .portuguese: "Sino de cristal", .italian: "Tintinnio cristallo",
            .arabic: "رنين بلوري", .chinese: "水晶清音", .japanese: "クリスタルリング", .korean: "크리스탈 딩"
        ],
        "Kalimba Pluck": [
            .english: "Kalimba Pluck", .german: "Kalimba", .french: "Pincement kalimba",
            .spanish: "Punteo kalimba", .portuguese: "Toque de kalimba", .italian: "Tocco kalimba",
            .arabic: "نغمة كاليمبا", .chinese: "卡林巴琴", .japanese: "カリンバ", .korean: "칼림바 플럭"
        ],
        "Deep Sub Tick": [
            .english: "Deep Sub Tick", .german: "Sub-Tick", .french: "Tic sub-basse",
            .spanish: "Sub tic profundo", .portuguese: "Sub-tick profundo", .italian: "Sub tick profondo",
            .arabic: "تكة عميقة", .chinese: "深沉微滴", .japanese: "サブティック", .korean: "딥 서브 틱"
        ],
        "Paper Sweep": [
            .english: "Paper Sweep", .german: "Papier-Wisch", .french: "Balayage papier",
            .spanish: "Barrer papel", .portuguese: "Varredura de papel", .italian: "Fruscio carta",
            .arabic: "مسح الورق", .chinese: "纸张拂动", .japanese: "ペーパースイープ", .korean: "페이퍼 스윕"
        ],
        "Velvet Poof": [
            .english: "Velvet Poof", .german: "Samt-Puff", .french: "Souffle velours",
            .spanish: "Soplo de terciopelo", .portuguese: "Sopro de veludo", .italian: "Soffio di velluto",
            .arabic: "نفخة مخملية", .chinese: "丝绒轻拂", .japanese: "ベルベットプーフ", .korean: "벨벳 푸프"
        ],
        "Parchment Flick": [
            .english: "Parchment Flick", .german: "Pergament-Flick", .french: "Piqure parchemin",
            .spanish: "Toque de pergamino", .portuguese: "Toque de pergaminho", .italian: "Tocco pergamena",
            .arabic: "نفضة رق", .chinese: "羊皮纸弹动", .japanese: "パーチメントフリック", .korean: "양피지 플릭"
        ],
        "Sub Dissolve": [
            .english: "Sub Dissolve", .german: "Sub-Auflösung", .french: "Dissolution douce",
            .spanish: "Disolución suave", .portuguese: "Dissolução suave", .italian: "Dissolvenza morbida",
            .arabic: "تلاشي هادئ", .chinese: "低频消散", .japanese: "サブディゾルブ", .korean: "서브 디졸브"
        ],
        "Velvet Glide": [
            .english: "Velvet Glide", .german: "Sanftes Gleiten", .french: "Glissement velouté",
            .spanish: "Deslizamiento suave", .portuguese: "Deslize suave", .italian: "Scorrimento vellutato",
            .arabic: "انزلاق ناعم", .chinese: "柔和滑动", .japanese: "ベルベットグライド", .korean: "벨벳 글라이드"
        ],
        "Marimba Duo": [
            .english: "Marimba Duo", .german: "Marimba-Duo", .french: "Duo marimba",
            .spanish: "Dúo de marimba", .portuguese: "Duo de marimba", .italian: "Duo marimba",
            .arabic: "ثنائي ماريمبا", .chinese: "马林巴双音", .japanese: "マリンバデュオ", .korean: "마림바 듀오"
        ],
        "Magnetic Dock": [
            .english: "Magnetic Dock", .german: "Magnet-Dock", .french: "Arrimage magnétique",
            .spanish: "Acople magnético", .portuguese: "Encaixe magnético", .italian: "Aggancio magnetico",
            .arabic: "قفل مغناطيسي", .chinese: "磁吸定位", .japanese: "マグネットドック", .korean: "마그네틱 독"
        ],
        "Air Swell": [
            .english: "Air Swell", .german: "Luft-Swell", .french: "Onde aérienne",
            .spanish: "Onda de aire", .portuguese: "Onda de ar", .italian: "Onda d'aria",
            .arabic: "تموج هوائي", .chinese: "空气涌动", .japanese: "エアスウェル", .korean: "에어 스웰"
        ],
        "Reverse Whoosh": [
            .english: "Reverse Whoosh", .german: "Rückwärts-Whoosh", .french: "Souffle inversé",
            .spanish: "Zumbido inverso", .portuguese: "Zumbido reverso", .italian: "Fruscio inverso",
            .arabic: "اندفاع عكسي", .chinese: "反向回溯", .japanese: "リバースフーシュ", .korean: "리버스 후쉬"
        ],
        "Rebound Pop": [
            .english: "Rebound Pop", .german: "Rebound-Pop", .french: "Rebondissement",
            .spanish: "Rebote ágil", .portuguese: "Ressalto ágil", .italian: "Rimbalzo pop",
            .arabic: "ارتداد خفيف", .chinese: "回弹轻音", .japanese: "リバウンドポップ", .korean: "리바운드 팝"
        ],
        "Paper Unfold": [
            .english: "Paper Unfold", .german: "Papier entfalten", .french: "Déplier papier",
            .spanish: "Desplegar papel", .portuguese: "Desdobrar papel", .italian: "Spiegare carta",
            .arabic: "فتح الورقة", .chinese: "展开纸张", .japanese: "ペーパーアンフォールド", .korean: "종이 펼치기"
        ],
        "Elastic Snap": [
            .english: "Elastic Snap", .german: "Elastischer Snap", .french: "Claquement élastique",
            .spanish: "Chasquido elástico", .portuguese: "Estalido elástico", .italian: "Scatto elastico",
            .arabic: "طقطقة مرنة", .chinese: "弹性吸附", .japanese: "エラスティックスナップ", .korean: "탄성 스냅"
        ],
        "Singing Bowl": [
            .english: "Singing Bowl", .german: "Klangschale", .french: "Bol chantant",
            .spanish: "Cuenco tibetano", .portuguese: "Taça tibetana", .italian: "Campana tibetana",
            .arabic: "وعاء الغناء", .chinese: "颂钵余音", .japanese: "シンギングボウル", .korean: "싱잉볼"
        ],
        "Kalimba Echo": [
            .english: "Kalimba Echo", .german: "Kalimba-Echo", .french: "Écho kalimba",
            .spanish: "Eco de kalimba", .portuguese: "Eco de kalimba", .italian: "Eco kalimba",
            .arabic: "صدى كاليمبا", .chinese: "卡林巴回声", .japanese: "カリンバエコー", .korean: "칼림바 에코"
        ],
        "Crystal Chime": [
            .english: "Crystal Chime", .german: "Kristall-Glocke", .french: "Carillon de cristal",
            .spanish: "Campana de cristal", .portuguese: "Sino de cristal", .italian: "Campanella cristallo",
            .arabic: "جرس بلوري", .chinese: "水晶风铃", .japanese: "クリスタルチャイム", .korean: "크리스탈 차임"
        ],
        "Bamboo Tap": [
            .english: "Bamboo Tap", .german: "Bambus-Tap", .french: "Frappe bambou",
            .spanish: "Toque de bambú", .portuguese: "Toque de bambu", .italian: "Tocco bambù",
            .arabic: "نقرة خيزران", .chinese: "竹音轻叩", .japanese: "バンブータップ", .korean: "대나무 탭"
        ],
        "Water Droplet": [
            .english: "Water Droplet", .german: "Wassertropfen", .french: "Goutte d'eau",
            .spanish: "Gota de agua", .portuguese: "Gota d'água", .italian: "Goccia d'acqua",
            .arabic: "قطرة ماء", .chinese: "清澈水滴", .japanese: "ウォータードロップ", .korean: "물방울"
        ],
        "Harmonic Bell": [
            .english: "Harmonic Bell", .german: "Harmonische Glocke", .french: "Cloche harmonique",
            .spanish: "Campana armónica", .portuguese: "Sino harmônico", .italian: "Campana armonica",
            .arabic: "جرس متناغم", .chinese: "和声铃音", .japanese: "ハーモニックベル", .korean: "하모닉 벨"
        ],
        "Show in Menu Bar": [
            .english: "Show in Menu Bar", .german: "In Menüleiste anzeigen", .french: "Afficher dans la barre des menus",
            .spanish: "Mostrar en la barra de menús", .portuguese: "Mostrar na barra de menus", .italian: "Mostra nella barra dei menu",
            .arabic: "عرض في شريط القوائم", .chinese: "在菜单栏中显示", .japanese: "メニューバーに表示", .korean: "메뉴 막대에 표시"
        ],
        "1 HOUR FOCUS": [
            .english: "1 HOUR FOCUS", .german: "1 STUNDE FOKUS", .french: "FOCUS 1 HEURE",
            .spanish: "ENFOQUE 1 HORA", .portuguese: "FOCO 1 HORA", .italian: "FOCUS 1 ORA",
            .arabic: "تركيز ساعة واحدة", .chinese: "1小时专注", .japanese: "1時間集中", .korean: "1시간 집중"
        ],
        "left": [
            .english: "left", .german: "übrig", .french: "restant",
            .spanish: "restante", .portuguese: "restante", .italian: "rimanente",
            .arabic: "متبقي", .chinese: "剩余", .japanese: "残り", .korean: "남음"
        ],
        "MIN LEFT": [
            .english: "MIN LEFT", .german: "MIN ÜBRIG", .french: "MIN RESTANTES",
            .spanish: "MIN RESTANTES", .portuguese: "MIN RESTANTES", .italian: "MIN RIMASTI",
            .arabic: "دقيقة متبقية", .chinese: "分钟剩余", .japanese: "分残り", .korean: "분 남음"
        ],
        "Postpone for today": [
            .english: "Postpone for today", .german: "Für heute aufschieben", .french: "Reporter pour aujourd'hui",
            .spanish: "Posponer para hoy", .portuguese: "Adiar para hoje", .italian: "Posticipa per oggi",
            .arabic: "تأجيل لليوم", .chinese: "推迟到今天以后", .japanese: "今日は延期", .korean: "오늘 연기"
        ],
        "Unpostpone for today": [
            .english: "Unpostpone for today", .german: "Aufschub aufheben", .french: "Annuler le report",
            .spanish: "Deshacer posposición", .portuguese: "Desfazer adiamento", .italian: "Annulla posticipo",
            .arabic: "إلغاء التأجيل", .chinese: "取消推迟", .japanese: "延期を解除", .korean: "연기 취소"
        ],
        "Open Interval": [
            .english: "Open Interval", .german: "Interval öffnen", .french: "Ouvrir Interval",
            .spanish: "Abrir Interval", .portuguese: "Abrir Interval", .italian: "Apri Interval",
            .arabic: "فتح Interval", .chinese: "打开 Interval", .japanese: "Intervalを開く", .korean: "Interval 열기"
        ],
        "Quit": [
            .english: "Quit", .german: "Beenden", .french: "Quitter",
            .spanish: "Salir", .portuguese: "Encerrar", .italian: "Esci",
            .arabic: "إنهاء", .chinese: "退出", .japanese: "終了", .korean: "종료"
        ],
        "Add 1-hour task...": [
            .english: "Add 1-hour task...", .german: "1-Stunden-Aufgabe hinzufügen...", .french: "Ajouter tâche 1 heure...",
            .spanish: "Añadir tarea de 1 hora...", .portuguese: "Adicionar tarefa de 1 hora...", .italian: "Aggiungi attività 1 ora...",
            .arabic: "إضافة مهمة لساعة واحدة...", .chinese: "添加1小时任务...", .japanese: "1時間のタスクを追加...", .korean: "1시간 할 일 추가..."
        ],
        "No tasks in 1 Hour focus.": [
            .english: "No tasks in 1 Hour focus.", .german: "Keine Aufgaben im 1-Stunden-Fokus.", .french: "Aucune tâche dans le focus 1 heure.",
            .spanish: "No hay tareas en el enfoque de 1 hora.", .portuguese: "Nenhuma tarefa no foco de 1 hora.", .italian: "Nessuna attività nel focus 1 ora.",
            .arabic: "لا توجد مهام في تركيز الساعة.", .chinese: "1小时专注中暂无任务。", .japanese: "1時間集中にタスクはありません。", .korean: "1시간 집중 작업이 없습니다."
        ],
        "NOTIFICATIONS": [
            .english: "NOTIFICATIONS", .german: "MITTEILUNGEN", .french: "NOTIFICATIONS",
            .spanish: "NOTIFICACIONES", .portuguese: "NOTIFICAÇÕES", .italian: "NOTIFICHE",
            .arabic: "الإشعارات", .chinese: "通知", .japanese: "通知", .korean: "알림"
        ],
        "Interval Notifications": [
            .english: "Interval Notifications", .german: "Intervall-Erinnerungen", .french: "Rappels d'intervalle",
            .spanish: "Recordatorios de intervalo", .portuguese: "Lembretes de intervalo", .italian: "Promemoria intervalli",
            .arabic: "تذكيرات الفواصل الزمنية", .chinese: "区间提醒", .japanese: "インターバル通知", .korean: "간격 알림"
        ],
        "Notifications are disabled in System Settings.": [
            .english: "Notifications are disabled in System Settings.",
            .german: "Mitteilungen sind in den Systemeinstellungen deaktiviert.",
            .french: "Les notifications sont désactivées dans les Réglages Système.",
            .spanish: "Las notificaciones están desactivadas en Ajustes del Sistema.",
            .portuguese: "As notificações estão desativadas nos Ajustes do Sistema.",
            .italian: "Le notifiche sono disattivate nelle Impostazioni di Sistema.",
            .arabic: "تم تعطيل الإشعارات في إعدادات النظام.",
            .chinese: "通知已在系统设置中被禁用。",
            .japanese: "システム設定で通知が無効になっています。",
            .korean: "시스템 설정에서 알림이 비활성화되어 있습니다."
        ],
        "Open System Settings": [
            .english: "Open System Settings", .german: "Systemeinstellungen öffnen", .french: "Ouvrir les Réglages Système",
            .spanish: "Abrir Ajustes del Sistema", .portuguese: "Abrir Ajustes do Sistema", .italian: "Apri Impostazioni di Sistema",
            .arabic: "فتح إعدادات النظام", .chinese: "打开系统设置", .japanese: "システム設定を開く", .korean: "시스템 설정 열기"
        ],
        "A new hour begins": [
            .english: "A new hour begins", .german: "Eine neue Stunde beginnt", .french: "Une nouvelle heure commence",
            .spanish: "Comienza una nueva hora", .portuguese: "Uma nova hora começa", .italian: "Inizia una nuova ora",
            .arabic: "تبدأ ساعة جديدة", .chinese: "新的一小时开始了", .japanese: "新しい1時間が始まります", .korean: "새로운 한 시간이 시작됩니다"
        ],
        "Time to choose your focus for the upcoming hour.": [
            .english: "Time to choose your focus for the upcoming hour.",
            .german: "Zeit, deinen Fokus für die nächste Stunde zu wählen.",
            .french: "Il est temps de choisir vos priorités pour l'heure à venir.",
            .spanish: "Es hora de elegir tu enfoque para la próxima hora.",
            .portuguese: "Hora de escolher seu foco para a próxima hora.",
            .italian: "È ora di scegliere il tuo obiettivo per la prossima ora.",
            .arabic: "حان الوقت لاختيار تركيزك للساعة القادمة.",
            .chinese: "该选择您下一小时的专注目标了。",
            .japanese: "次の1時間の集中項目を選びましょう。",
            .korean: "다음 한 시간 동안 집중할 작업을 선택하세요."
        ],
        "A new day begins": [
            .english: "A new day begins", .german: "Ein neuer Tag beginnt", .french: "Une nouvelle journée commence",
            .spanish: "Comienza un nuevo día", .portuguese: "Um novo dia começa", .italian: "Inizia una nuova giornata",
            .arabic: "يبدأ يوم جديد", .chinese: "新的一天开始了", .japanese: "新しい一日が始まります", .korean: "새로운 하루가 시작됩니다"
        ],
        "What would you like to focus on today?": [
            .english: "What would you like to focus on today?",
            .german: "Worauf möchtest du dich heute konzentrieren?",
            .french: "Sur quoi souhaitez-vous vous concentrer aujourd'hui ?",
            .spanish: "¿En qué te gustaría enfocarte hoy?",
            .portuguese: "No que você gostaria de se concentrar hoje?",
            .italian: "Su cosa vorresti concentrarti oggi?",
            .arabic: "على ماذا تود أن تركز اليوم؟",
            .chinese: "今天您想专注于什么？",
            .japanese: "今日は何に集中しますか？",
            .korean: "오늘 어떤 일에 집중하고 싶으신가요?"
        ],
        "A new week begins": [
            .english: "A new week begins", .german: "Eine neue Woche startet", .french: "Une nouvelle semaine commence",
            .spanish: "Comienza una nueva semana", .portuguese: "Uma nova semana começa", .italian: "Inizia una nuova settimana",
            .arabic: "يبدأ أسبوع جديد", .chinese: "新的一周开始了", .japanese: "新しい一週間が始まります", .korean: "새로운 한 주가 시작됩니다"
        ],
        "Time to set your priorities for the week.": [
            .english: "Time to set your priorities for the week.",
            .german: "Zeit, deine Prioritäten für die Woche zu setzen.",
            .french: "Il est temps de définir vos priorités pour la semaine.",
            .spanish: "Es hora de establecer tus prioridades para la semana.",
            .portuguese: "Hora de definir suas prioridades para a semana.",
            .italian: "È ora di stabilire le tue priorità per la settimana.",
            .arabic: "حان الوقت لتحديد أولوياتك لهذا الأسبوع.",
            .chinese: "该设定您本周的优先事项了。",
            .japanese: "今週の優先順位を設定しましょう。",
            .korean: "이번 주의 우선순위를 정할 시간입니다."
        ],
        "A new month begins": [
            .english: "A new month begins", .german: "Ein neuer Monat bricht an", .french: "Un nouveau mois commence",
            .spanish: "Comienza un nuevo mes", .portuguese: "Um novo mês começa", .italian: "Inizia un nuovo mese",
            .arabic: "يبدأ شهر جديد", .chinese: "新的一月开始了", .japanese: "新しい月が始まります", .korean: "새로운 한 달이 시작됩니다"
        ],
        "Time to review your monthly goals.": [
            .english: "Time to review your monthly goals.",
            .german: "Zeit, deine Monatsziele zu überprüfen.",
            .french: "Il est temps de revoir vos objectifs du mois.",
            .spanish: "Es hora de revisar tus objetivos mensuales.",
            .portuguese: "Hora de revisar seus objetivos do mês.",
            .italian: "È ora di rivedere i tuoi obiettivi mensili.",
            .arabic: "حان الوقت لمراجعة أهدافك الشهرية.",
            .chinese: "该回顾您的月度目标了。",
            .japanese: "今月の目標を確認しましょう。",
            .korean: "이번 달의 목표를 점검할 시간입니다."
        ],
        "A new year begins": [
            .english: "A new year begins", .german: "Ein neues Jahr beginnt", .french: "Une nouvelle année commence",
            .spanish: "Comienza un nuevo año", .portuguese: "Um novo ano começa", .italian: "Inizia un nuovo anno",
            .arabic: "تبدأ سنة جديدة", .chinese: "新的一年开始了", .japanese: "新しい一年が始まります", .korean: "새로운 한 해가 시작됩니다"
        ],
        "Reflect on the past year and set new goals.": [
            .english: "Reflect on the past year and set new goals.",
            .german: "Blicke zurück und setze deine Ziele für das neue Jahr.",
            .french: "Faites le point sur l'année écoulée et fixez vos nouveaux objectifs.",
            .spanish: "Reflexiona sobre el año pasado y establece nuevos objetivos.",
            .portuguese: "Reflita sobre o ano que passou e defina novas metas.",
            .italian: "Rifletti sull'anno passato e stabilisci nuovi obiettivi.",
            .arabic: "تأمل في العام الماضي وحدد أهدافًا جديدة.",
            .chinese: "回顾过去的一年，并设定新一年的目标。",
            .japanese: "昨年を振り返り、新しい年の目標を設定しましょう。",
            .korean: "지난 한 해를 돌아보고 새해 목표를 설정하세요."
        ],
        "A new interval begins": [
            .english: "A new interval begins", .german: "Ein neues Intervall beginnt", .french: "Un nouvel intervalle commence",
            .spanish: "Comienza un nuevo intervalo", .portuguese: "Um novo intervalo começa", .italian: "Inizia un nuovo intervallo",
            .arabic: "يبدأ فاصل زمني جديد", .chinese: "新的区间开始了", .japanese: "新しいインターバルが始まります", .korean: "새로운 간격이 시작됩니다"
        ],
        "Time to review and plan your tasks.": [
            .english: "Time to review and plan your tasks.",
            .german: "Zeit, deine Aufgaben zu überprüfen und zu planen.",
            .french: "Il est temps de revoir et planifier vos tâches.",
            .spanish: "Es hora de revisar y planificar tus tareas.",
            .portuguese: "Hora de revisar e planejar suas tarefas.",
            .italian: "È ora di rivedere e pianificare i tuoi compiti.",
            .arabic: "حان الوقت لمراجعة وتخطيط مهامك.",
            .chinese: "该审查并规划您的任务了。",
            .japanese: "タスクを確認して計画しましょう。",
            .korean: "작업을 검토하고 계획할 시간입니다."
        ],
        "Account created! Check your email to confirm, then sign in.": [
            .english: "Account created! Check your email to confirm, then sign in.",
            .german: "Konto erstellt! Bitte bestätige deine E-Mail und melde dich an.",
            .french: "Compte créé ! Vérifiez vos e-mails pour confirmer, puis connectez-vous.",
            .spanish: "¡Cuenta creada! Revisa tu correo para confirmar e inicia sesión.",
            .portuguese: "Conta criada! Verifique seu e-mail para confirmar e faça login.",
            .italian: "Account creato! Controlla la tua email per confermare ed effettua l'accesso.",
            .arabic: "تم إنشاء الحساب! تحقق من بريدك الإلكتروني للتأكيد ثم سجّل الدخول.",
            .chinese: "账户已创建！请查看您的邮箱进行验证，然后登录。",
            .japanese: "アカウントが作成されました！メールを確認して承認後、ログインしてください。",
            .korean: "계정이 생성되었습니다! 이메일을 확인하여 인증한 후 로그인하세요."
        ],
        "IMPORT TASKS & LISTS": [
            .english: "IMPORT TASKS & LISTS", .german: "AUFGABEN & LISTEN IMPORTIEREN", .french: "IMPORTER TÂCHES & LISTES",
            .spanish: "IMPORTAR TAREAS Y LISTAS", .portuguese: "IMPORTAR TAREFAS E LISTAS", .italian: "IMPORTA ATTIVITÀ E LISTE",
            .arabic: "استيراد المهام والقوائم", .chinese: "导入任务与清单", .japanese: "タスクとリストのインポート", .korean: "작업 및 목록 가져오기"
        ],
        "REVIEW & CATEGORIZE": [
            .english: "REVIEW & CATEGORIZE", .german: "ÜBERPRÜFEN & KATEGORISIEREN", .french: "VÉRIFIER & CATÉGORISER",
            .spanish: "REVISAR Y CATEGORIZAR", .portuguese: "REVISAR E CATEGORIZAR", .italian: "CONTROLLA E CATEGORIZZA",
            .arabic: "مراجعة وتصنيف", .chinese: "审查并分类", .japanese: "確認とカテゴリ分け", .korean: "검토 및 분류"
        ],
        "Migrate from your existing apps": [
            .english: "Migrate from your existing apps", .german: "Aus deinen bisherigen Apps migrieren", .french: "Migrez depuis vos applications existantes",
            .spanish: "Migra desde tus aplicaciones existentes", .portuguese: "Migre de seus aplicativos existentes", .italian: "Migra dalle tue app esistenti",
            .arabic: "الانتقال من تطبيقاتك الحالية", .chinese: "从您现有的应用迁移", .japanese: "既存のアプリから移行する", .korean: "기존 앱에서 마이그레이션하기"
        ],
        "Drag tasks into your preferred intervals": [
            .english: "Drag tasks into your preferred intervals", .german: "Ziehe Aufgaben in deine gewünschten Intervalle", .french: "Faites glisser les tâches dans vos intervalles",
            .spanish: "Arrastra tareas a tus intervalos preferidos", .portuguese: "Arraste tarefas para os intervalos desejados", .italian: "Trascina le attività nei tuoi intervalli",
            .arabic: "اسحب المهام إلى الفترات المفضلة لديك", .chinese: "将任务拖入您偏好的区间", .japanese: "タスクをお好みのインターバルにドラッグ", .korean: "원하는 간격으로 작업을 드래그하세요"
        ],
        "HOW TO EXPORT:": [
            .english: "HOW TO EXPORT:", .german: "SO EXPORTIERST DU:", .french: "COMMENT EXPORTER :",
            .spanish: "CÓMO EXPORTAR:", .portuguese: "COMO EXPORTAR:", .italian: "COME ESPORTARE:",
            .arabic: "كيفية التصدير:", .chinese: "如何导出：", .japanese: "エクスポート方法：", .korean: "내보내는 방법:"
        ],
        "Analyzing tasks and lists...": [
            .english: "Analyzing tasks and lists...", .german: "Analysiere Aufgaben und Listen...", .french: "Analyse des tâches et listes...",
            .spanish: "Analizando tareas y listas...", .portuguese: "Analisando tarefas e listas...", .italian: "Analisi delle attività e liste...",
            .arabic: "جارٍ تحليل المهام والقوائم...", .chinese: "正在分析任务与清单...", .japanese: "タスクとリストを分析中...", .korean: "작업 및 목록 분석 중..."
        ],
        "Drag & drop your export file here": [
            .english: "Drag & drop your export file here", .german: "Exportdatei hierhin ziehen & ablegen", .french: "Glissez et déposez votre fichier ici",
            .spanish: "Arrastra y suelta tu archivo de exportación aquí", .portuguese: "Arraste e solte o arquivo aqui", .italian: "Trascina e rilascia qui il file",
            .arabic: "اسحب وأفلت ملف التصدير هنا", .chinese: "将导出文件拖放到此处", .japanese: "ここにエクスポートファイルをドラッグ＆ドロップ", .korean: "여기에 내보내기 파일을 드래그 앤 드롭하세요"
        ],
        "Supported formats: .csv, .json, .ics": [
            .english: "Supported formats: .csv, .json, .ics", .german: "Unterstützte Formate: .csv, .json, .ics", .french: "Formats pris en charge : .csv, .json, .ics",
            .spanish: "Formatos soportados: .csv, .json, .ics", .portuguese: "Formatos suportados: .csv, .json, .ics", .italian: "Formati supportati: .csv, .json, .ics",
            .arabic: "التنسيقات المدعومة: .csv, .json, .ics", .chinese: "支持的格式：.csv, .json, .ics", .japanese: "対応形式：.csv, .json, .ics", .korean: "지원 형식: .csv, .json, .ics"
        ],
        "Choose File...": [
            .english: "Choose File...", .german: "Datei auswählen...", .french: "Choisir un fichier...",
            .spanish: "Elegir archivo...", .portuguese: "Escolher arquivo...", .italian: "Scegli file...",
            .arabic: "اختر ملفاً...", .chinese: "选择文件...", .japanese: "ファイルを選択...", .korean: "파일 선택..."
        ],
        "Interval Tasks": [
            .english: "Interval Tasks", .german: "Intervall-Aufgaben", .french: "Tâches d'intervalle",
            .spanish: "Tareas de intervalo", .portuguese: "Tarefas de intervalo", .italian: "Attività a intervalli",
            .arabic: "مهام الفواصل", .chinese: "区间任务", .japanese: "インターバルタスク", .korean: "인터벌 작업"
        ],
        "Scratchpad Lists": [
            .english: "Scratchpad Lists", .german: "Notizlisten", .french: "Listes de notes",
            .spanish: "Listas de notas", .portuguese: "Listas de notas", .italian: "Liste di appunti",
            .arabic: "قوائم الملاحظات", .chinese: "随手记清单", .japanese: "メモリスト", .korean: "스크래치패드 목록"
        ],
        "Change File": [
            .english: "Change File", .german: "Datei ändern", .french: "Changer de fichier",
            .spanish: "Cambiar archivo", .portuguese: "Alterar arquivo", .italian: "Cambia file",
            .arabic: "تغيير الملف", .chinese: "更改文件", .japanese: "ファイルを変更", .korean: "파일 변경"
        ],
        "IMPORT EVERYTHING": [
            .english: "IMPORT EVERYTHING", .german: "ALLES IMPORTIEREN", .french: "TOUT IMPORTER",
            .spanish: "IMPORTAR TODO", .portuguese: "IMPORTAR TUDO", .italian: "IMPORTA TUTTO",
            .arabic: "استيراد كل شيء", .chinese: "导入全部", .japanese: "すべてインポート", .korean: "모두 가져오기"
        ],
        "No tasks": [
            .english: "No tasks", .german: "Keine Aufgaben", .french: "Aucune tâche",
            .spanish: "Sin tareas", .portuguese: "Sem tarefas", .italian: "Nessuna attività",
            .arabic: "لا توجد مهام", .chinese: "无任务", .japanese: "タスクなし", .korean: "작업 없음"
        ],
        "No custom lists": [
            .english: "No custom lists", .german: "Keine eigenen Listen", .french: "Aucune liste personnalisée",
            .spanish: "Sin listas personalizadas", .portuguese: "Sem listas personalizadas", .italian: "Nessuna lista personalizzata",
            .arabic: "لا توجد قوائم مخصصة", .chinese: "无自定义清单", .japanese: "カスタムリストなし", .korean: "사용자 지정 목록 없음"
        ],
        "more items": [
            .english: "more items", .german: "weitere Einträge", .french: "éléments supplémentaires",
            .spanish: "elementos más", .portuguese: "mais itens", .italian: "altri elementi",
            .arabic: "عناصر إضافية", .chinese: "项更多内容", .japanese: "件の追加項目", .korean: "개 항목 더보기"
        ],
        "DATA & IMPORT": [
            .english: "DATA & IMPORT", .german: "DATEN & IMPORT", .french: "DONNÉES & IMPORTATION",
            .spanish: "DATOS E IMPORTACIÓN", .portuguese: "DADOS E IMPORTAÇÃO", .italian: "DATI E IMPORTAZIONE",
            .arabic: "البيانات والاستيراد", .chinese: "数据与导入", .japanese: "データとインポート", .korean: "데이터 및 가져오기"
        ],
        "Import from other apps (TickTick, To Do, Todoist...)": [
            .english: "Import from other apps (TickTick, To Do, Todoist...)",
            .german: "Aus anderen Apps importieren (TickTick, To Do, Todoist...)",
            .french: "Importer depuis d'autres applications (TickTick, To Do, Todoist...)",
            .spanish: "Importar desde otras apps (TickTick, To Do, Todoist...)",
            .portuguese: "Importar de outros apps (TickTick, To Do, Todoist...)",
            .italian: "Importa da altre app (TickTick, To Do, Todoist...)",
            .arabic: "استيراد من تطبيقات أخرى (TickTick, To Do, Todoist...)",
            .chinese: "从其他应用导入（TickTick、To Do、Todoist...）",
            .japanese: "他のアプリからインポート（TickTick、To Do、Todoist...）",
            .korean: "다른 앱에서 가져오기 (TickTick, To Do, Todoist...)"
        ],
        "WELCOME TO INTERVAL": [
            .english: "WELCOME TO INTERVAL", .german: "WILLKOMMEN BEI INTERVAL", .french: "BIENVENUE SUR INTERVAL",
            .spanish: "BIENVENIDO A INTERVAL", .portuguese: "BEM-VINDO AO INTERVAL", .italian: "BENVENUTO SU INTERVAL",
            .arabic: "مرحباً بك في INTERVAL", .chinese: "欢迎使用 INTERVAL", .japanese: "INTERVALへようこそ", .korean: "INTERVAL에 오신 것을 환영합니다"
        ],
        "Import your existing tasks from TickTick, Microsoft To Do, Todoist or Apple Reminders, or start fresh.": [
            .english: "Import your existing tasks from TickTick, Microsoft To Do, Todoist or Apple Reminders, or start fresh.",
            .german: "Importiere deine Aufgaben aus TickTick, Microsoft To Do, Todoist oder Apple Erinnerungen, oder starte direkt.",
            .french: "Importez vos tâches depuis TickTick, Microsoft To Do, Todoist ou Rappels Apple, ou commencez à zéro.",
            .spanish: "Importa tus tareas existentes desde TickTick, Microsoft To Do, Todoist o Recordatorios de Apple, o empieza de cero.",
            .portuguese: "Importe suas tarefas do TickTick, Microsoft To Do, Todoist ou Apple Lembretes, ou comece do zero.",
            .italian: "Importa le tue attività da TickTick, Microsoft To Do, Todoist o Promemoria Apple, oppure inizia da zero.",
            .arabic: "استورد مهامك الحالية من TickTick أو Microsoft To Do أو Todoist أو تذكيرات Apple، أو ابدأ من جديد.",
            .chinese: "从 TickTick、Microsoft To Do、Todoist 或 Apple 提醒事项导入您现有的任务，或直接开始。",
            .japanese: "TickTick、Microsoft To Do、Todoist、Appleリマインダーから既存のタスクをインポートするか、新しく始めましょう。",
            .korean: "TickTick, Microsoft To Do, Todoist 또는 Apple 미리 알림에서 기존 작업을 가져오거나 새로 시작하세요."
        ],
        "Import Tasks": [
            .english: "Import Tasks", .german: "Aufgaben importieren", .french: "Importer des tâches",
            .spanish: "Importar tareas", .portuguese: "Importar tarefas", .italian: "Importa attività",
            .arabic: "استيراد المهام", .chinese: "导入任务", .japanese: "タスクをインポート", .korean: "작업 가져오기"
        ],
        "Start Fresh": [
            .english: "Start Fresh", .german: "Neu beginnen", .french: "Commencer à zéro",
            .spanish: "Empezar de cero", .portuguese: "Começar do zero", .italian: "Inizia da capo",
            .arabic: "البدء من جديد", .chinese: "从空白开始", .japanese: "新規スタート", .korean: "새로 시작하기"
        ],
        "No tasks or lists found in the file.": [
            .english: "No tasks or lists found in the file.", .german: "Keine Aufgaben oder Listen in der Datei gefunden.", .french: "Aucune tâche ou liste trouvée dans le fichier.",
            .spanish: "No se encontraron tareas o listas en el archivo.", .portuguese: "Nenhuma tarefa ou lista encontrada no arquivo.", .italian: "Nessuna attività o lista trovata nel file.",
            .arabic: "لم يتم العثور على مهام أو قوائم في الملف.", .chinese: "文件中未找到任何任务或清单。", .japanese: "ファイル内にタスクやリストが見つかりませんでした。", .korean: "파일에서 작업이나 목록을 찾을 수 없습니다."
        ],
        "Open TickTick on the Web (ticktick.com) — not available in mobile/desktop apps.": [
            .english: "Open TickTick on the Web (ticktick.com) — not available in mobile/desktop apps.",
            .german: "Öffne TickTick im Web (ticktick.com) — in Desktop/Mobile-Apps nicht verfügbar.",
            .french: "Ouvrez TickTick sur le Web (ticktick.com) — indisponible sur mobile/bureau.",
            .spanish: "Abre TickTick en la web (ticktick.com) — no disponible en apps.",
            .portuguese: "Abra o TickTick na Web (ticktick.com) — não disponível nos apps.",
            .italian: "Apri TickTick sul Web (ticktick.com) — non disponibile nelle app.",
            .arabic: "افتح TickTick على الويب (ticktick.com) — غير متوفر في التطبيقات.",
            .chinese: "在网页端打开 TickTick (ticktick.com) — 移动/桌面应用中不提供。",
            .japanese: "Web版TickTickを開く (ticktick.com) — モバイル/デスクトップアプリでは利用不可。",
            .korean: "웹에서 TickTick 열기 (ticktick.com) — 모바일/데스크톱 앱에서는 미지원."
        ],
        "Click your Profile Avatar (top-left) → Settings ⚙️ → Account → Backup & Restore.": [
            .english: "Click your Profile Avatar (top-left) → Settings ⚙️ → Account → Backup & Restore.",
            .german: "Klicke auf dein Profilbild (oben links) → Einstellungen ⚙️ → Konto → Backup & Wiederherstellen.",
            .french: "Cliquez sur votre avatar (en haut à gauche) → Paramètres ⚙️ → Compte → Sauvegarde.",
            .spanish: "Haz clic en tu avatar (arriba izquierda) → Ajustes ⚙️ → Cuenta → Copia de seguridad.",
            .portuguese: "Clique no seu avatar (canto superior esquerdo) → Configurações ⚙️ → Conta → Backup.",
            .italian: "Fai clic sul tuo avatar (in alto a sinistra) → Impostazioni ⚙️ → Account → Backup.",
            .arabic: "انقر فوق صورتك الرمزية (أعلى اليسار) ← الإعدادات ⚙️ ← الحساب ← النسخ الاحتياطي.",
            .chinese: "点击左上角头像 → 设置 ⚙️ → 账户 → 备份与恢复。",
            .japanese: "左上のアバターをクリック → 設定 ⚙️ → アカウント → バックアップと復元。",
            .korean: "왼쪽 상단 프로필 클릭 → 설정 ⚙️ → 계정 → 백업 및 복원."
        ],
        "Click 'Generate Backup' to download your CSV file and drag it here.": [
            .english: "Click 'Generate Backup' to download your CSV file and drag it here.",
            .german: "Klicke auf 'Backup erstellen', lade die CSV herunter und ziehe sie hierher.",
            .french: "Cliquez sur 'Générer une sauvegarde', téléchargez le CSV et déposez-le ici.",
            .spanish: "Haz clic en 'Generar copia', descarga el archivo CSV y arrástralo aquí.",
            .portuguese: "Clique em 'Gerar Backup', baixe o arquivo CSV e arraste-o para cá.",
            .italian: "Fai clic su 'Genera backup', scarica il file CSV e trascinalo qui.",
            .arabic: "انقر على 'إنشاء نسخة احتياطية' لتنزيل ملف CSV واسحبه هنا.",
            .chinese: "点击'生成备份'下载 CSV 文件并拖放到此处。",
            .japanese: "「バックアップ作成」をクリックしてCSVをダウンロードし、ここにドラッグします。",
            .korean: "'백업 생성'을 클릭하여 CSV 파일을 다운로드하고 여기에 드래그하세요."
        ],
        "Open Outlook / Microsoft To Do on the Web (outlook.live.com).": [
            .english: "Open Outlook / Microsoft To Do on the Web (outlook.live.com).",
            .german: "Öffne Outlook / Microsoft To Do im Web (outlook.live.com).",
            .french: "Ouvrez Outlook / Microsoft To Do sur le Web (outlook.live.com).",
            .spanish: "Abre Outlook / Microsoft To Do en la web (outlook.live.com).",
            .portuguese: "Abra o Outlook / Microsoft To Do na Web (outlook.live.com).",
            .italian: "Apri Outlook / Microsoft To Do sul Web (outlook.live.com).",
            .arabic: "افتح Outlook / Microsoft To Do على الويب (outlook.live.com).",
            .chinese: "在网页端打开 Outlook / Microsoft To Do (outlook.live.com)。",
            .japanese: "Web版のOutlook / Microsoft To Doを開く (outlook.live.com)。",
            .korean: "웹에서 Outlook / Microsoft To Do 열기 (outlook.live.com)."
        ],
        "Go to Settings ⚙️ → General → Privacy and data → Export mailbox.": [
            .english: "Go to Settings ⚙️ → General → Privacy and data → Export mailbox.",
            .german: "Gehe zu Einstellungen ⚙️ → Allgemein → Datenschutz & Daten → Postfach exportieren.",
            .french: "Allez dans Paramètres ⚙️ → Général → Confidentialité et données → Exporter la boîte aux lettres.",
            .spanish: "Ve a Ajustes ⚙️ → General → Privacidad y datos → Exportar buzón.",
            .portuguese: "Vá para Configurações ⚙️ → Geral → Privacidade e dados → Exportar caixa de correio.",
            .italian: "Vai su Impostazioni ⚙️ → Generale → Privacy e dati → Esporta cassetta postale.",
            .arabic: "انتقل إلى الإعدادات ⚙️ ← عام ← الخصوصية والبيانات ← تصدير صندوق البريد.",
            .chinese: "前往 设置 ⚙️ → 常规 → 隐私与数据 → 导出邮箱。",
            .japanese: "設定 ⚙️ → 全般 → プライバシーとデータ → メールボックスのエクスポート へ移動。",
            .korean: "설정 ⚙️ → 일반 → 개인 정보 및 데이터 → 사서함 내보내기로 이동."
        ],
        "Or copy/save your list items into a CSV/JSON file and drop it here.": [
            .english: "Or copy/save your list items into a CSV/JSON file and drop it here.",
            .german: "Oder kopiere/speichere deine Listeneinträge als CSV/JSON und ziehe die Datei hierher.",
            .french: "Ou copiez/enregistrez vos listes au format CSV/JSON et déposez le fichier ici.",
            .spanish: "O copia/guarda los elementos de tu lista en un archivo CSV/JSON y suéltalo aquí.",
            .portuguese: "Ou copie/salve seus itens em um arquivo CSV/JSON e solte o arquivo aqui.",
            .italian: "Oppure copia/salva le tue liste in un file CSV/JSON e rilascialo qui.",
            .arabic: "أو انسخ/احفظ عناصر قائمتك في ملف CSV/JSON وأفلته هنا.",
            .chinese: "或将您的清单条目保存为 CSV/JSON 文件并拖放到此处。",
            .japanese: "またはリストをCSV/JSONファイルとして保存し、ここにドロップします。",
            .korean: "또는 목록 항목을 CSV/JSON 파일로 복사/저장하여 여기에 드롭하세요."
        ],
        "Open Todoist on Web or Desktop (todoist.com).": [
            .english: "Open Todoist on Web or Desktop (todoist.com).",
            .german: "Öffne Todoist im Web oder Desktop (todoist.com).",
            .french: "Ouvrez Todoist sur le Web ou l'application (todoist.com).",
            .spanish: "Abre Todoist en la web o escritorio (todoist.com).",
            .portuguese: "Abra o Todoist na Web ou no Desktop (todoist.com).",
            .italian: "Apri Todoist su Web o Desktop (todoist.com).",
            .arabic: "افتح Todoist على الويب أو سطح المكتب (todoist.com).",
            .chinese: "在网页端或桌面端打开 Todoist (todoist.com)。",
            .japanese: "WebまたはデスクトップでTodoistを開く (todoist.com)。",
            .korean: "웹 또는 데스크톱에서 Todoist 열기 (todoist.com)."
        ],
        "Click your Profile Avatar (top-left) → Settings ⚙️ → Backups.": [
            .english: "Click your Profile Avatar (top-left) → Settings ⚙️ → Backups.",
            .german: "Klicke auf dein Profilbild (oben links) → Einstellungen ⚙️ → Backups.",
            .french: "Cliquez sur votre avatar (en haut à gauche) → Paramètres ⚙️ → Sauvegardes.",
            .spanish: "Haz clic en tu avatar (arriba izquierda) → Ajustes ⚙️ → Copias de seguridad.",
            .portuguese: "Clique no seu avatar (canto superior esquerdo) → Configurações ⚙️ → Backups.",
            .italian: "Fai clic sul tuo avatar (in alto a sinistra) → Impostazioni ⚙️ → Backup.",
            .arabic: "انقر فوق صورتك الرمزية (أعلى اليسار) ← الإعدادات ⚙️ ← النسخ الاحتياطية.",
            .chinese: "点击左上角头像 → 设置 ⚙️ → 备份。",
            .japanese: "左上のアバターをクリック → 設定 ⚙️ → バックアップ。",
            .korean: "왼쪽 상단 프로필 클릭 → 설정 ⚙️ → 백업."
        ],
        "Download your latest backup (.zip / .csv) and drag the tasks CSV file here.": [
            .english: "Download your latest backup (.zip / .csv) and drag the tasks CSV file here.",
            .german: "Lade dein neuestes Backup herunter (.zip / .csv) und ziehe die Aufgaben-CSV hierher.",
            .french: "Téléchargez votre dernière sauvegarde (.zip / .csv) et déposez le CSV des tâches ici.",
            .spanish: "Descarga tu última copia (.zip / .csv) y arrastra el archivo CSV de tareas aquí.",
            .portuguese: "Baixe seu backup mais recente (.zip / .csv) e arraste o arquivo CSV de tarefas para cá.",
            .italian: "Scarica il tuo ultimo backup (.zip / .csv) e trascina qui il file CSV delle attività.",
            .arabic: "قم بتنزيل أحدث نسخة احتياطية واسحب ملف CSV الخاص بالمهام هنا.",
            .chinese: "下载您最新的备份文件 (.zip / .csv) 并将任务 CSV 文件拖放到此处。",
            .japanese: "最新のバックアップ (.zip / .csv) をダウンロードし、タスクCSVファイルをここにドラッグします。",
            .korean: "최신 백업(.zip / .csv)을 다운로드하고 작업 CSV 파일을 여기에 드래그하세요."
        ],
        "Open Apple Reminders on your Mac.": [
            .english: "Open Apple Reminders on your Mac.",
            .german: "Öffne Apple Erinnerungen auf deinem Mac.",
            .french: "Ouvrez Rappels Apple sur votre Mac.",
            .spanish: "Abre Recordatorios de Apple en tu Mac.",
            .portuguese: "Abra o Apple Lembretes no seu Mac.",
            .italian: "Apri Promemoria Apple sul Mac.",
            .arabic: "افتح تذكيرات Apple على جهاز Mac.",
            .chinese: "在 Mac 上打开 Apple 提醒事项。",
            .japanese: "MacでAppleリマインダーを開きます。",
            .korean: "Mac에서 Apple 미리 알림을 엽니다."
        ],
        "Select a list from the sidebar → File → Export... (saves a .ics calendar file).": [
            .english: "Select a list from the sidebar → File → Export... (saves a .ics calendar file).",
            .german: "Wähle eine Liste in der Seitenleiste → Ablage → Exportieren... (speichert eine .ics-Datei).",
            .french: "Sélectionnez une liste dans la barre latérale → Fichier → Exporter... (enregistre un .ics).",
            .spanish: "Selecciona una lista en la barra lateral → Archivo → Exportar... (guarda un archivo .ics).",
            .portuguese: "Selecione uma lista na barra lateral → Arquivo → Exportar... (salva um arquivo .ics).",
            .italian: "Seleziona una lista dalla barra laterale → File → Esporta... (salva un file .ics).",
            .arabic: "حدد قائمة من الشريط الجانبي ← ملف ← تصدير... (يحفظ ملف .ics).",
            .chinese: "从侧边栏选择清单 → 文件 → 导出...（保存为 .ics 日历文件）。",
            .japanese: "サイドバーからリストを選択 → ファイル → 書き出す...（.icsカレンダーファイルとして保存）。",
            .korean: "사이드바에서 목록 선택 → 파일 → 내보내기... (.ics 캘린더 파일로 저장)."
        ],
        "Or select tasks (⌘A), copy and paste into a text file, and drop it here.": [
            .english: "Or select tasks (⌘A), copy and paste into a text file, and drop it here.",
            .german: "Oder wähle Aufgaben aus (⌘A), kopiere und füge sie in eine Textdatei ein und ziehe sie hierher.",
            .french: "Ou sélectionnez les tâches (⌘A), copiez-les dans un fichier texte et déposez-le ici.",
            .spanish: "O selecciona tareas (⌘A), copia y pega en un archivo de texto y suéltalo aquí.",
            .portuguese: "Ou selecione tarefas (⌘A), copie e cole em um arquivo de texto e solte-o aqui.",
            .italian: "Oppure seleziona le attività (⌘A), copia e incolla in un file di testo e rilascialo qui.",
            .arabic: "أو حدد المهام (⌘A)، وانسخها والصقها في ملف نصي، وأفلتها هنا.",
            .chinese: "或选中任务（⌘A），复制并粘贴到文本文件中，然后拖放到此处。",
            .japanese: "またはタスクを選択 (⌘A) してテキストファイルに貼り付け、ここにドロップします。",
            .korean: "또는 작업 선택(⌘A) 후 텍스트 파일에 복사하여 붙여넣고 여기에 드롭하세요."
        ],
        "Export tasks from Excel, Numbers, Sheets or any tool into a .csv, .tsv, or .json file.": [
            .english: "Export tasks from Excel, Numbers, Sheets or any tool into a .csv, .tsv, or .json file.",
            .german: "Exportiere Aufgaben aus Excel, Numbers, Sheets oder anderen Tools als .csv, .tsv oder .json.",
            .french: "Exportez les tâches depuis Excel, Numbers, Sheets ou tout outil au format .csv, .tsv ou .json.",
            .spanish: "Exporta tareas desde Excel, Numbers, Sheets o cualquier herramienta a un archivo .csv, .tsv o .json.",
            .portuguese: "Exporte tarefas do Excel, Numbers, Planilhas ou qualquer ferramenta para um arquivo .csv, .tsv ou .json.",
            .italian: "Esporta attività da Excel, Numbers, Fogli o qualsiasi strumento in un file .csv, .tsv o .json.",
            .arabic: "قم بتصدير المهام من Excel أو Numbers أو Sheets أو أي أداة إلى ملف .csv أو .tsv أو .json.",
            .chinese: "从 Excel、Numbers、表格或任何工具中将任务导出为 .csv、.tsv 或 .json 文件。",
            .japanese: "Excel、Numbers、スプレッドシートなどから.csv、.tsv、または.jsonファイルとしてタスクをエクスポートします。",
            .korean: "Excel, Numbers, 스프레드시트 또는 모든 도구에서 작업을 .csv, .tsv 또는 .json 파일로 내보냅니다."
        ],
        "Ensure columns include task titles/names and optional due dates.": [
            .english: "Ensure columns include task titles/names and optional due dates.",
            .german: "Achte darauf, dass Spalten für Aufgabentitel/Namen und optionale Fälligkeitsdaten enthalten sind.",
            .french: "Assurez-vous que les colonnes incluent les titres des tâches et les dates d'échéance facultatives.",
            .spanish: "Asegúrate de que las columnas incluyan títulos/nombres de tareas y fechas de vencimiento opcionales.",
            .portuguese: "Certifique-se de que as colunas incluam títulos de tarefas e datas de vencimento opcionais.",
            .italian: "Assicurati che le colonne includano titoli/nomi delle attività e date di scadenza opzionali.",
            .arabic: "تأكد من أن الأعمدة تتضمن عناوين/أسماء المهام والتواريخ المستحقة الاختيارية.",
            .chinese: "确保列中包含任务标题/名称以及可选的截止日期。",
            .japanese: "列にタスクのタイトル/名前と任意の期日が含まれていることを確認してください。",
            .korean: "열에 작업 제목/이름 및 선택적 마감일이 포함되어 있는지 확인하세요."
        ],
        "Drop the file here to review and categorize into intervals.": [
            .english: "Drop the file here to review and categorize into intervals.",
            .german: "Ziehe die Datei hierher, um sie zu überprüfen und in Intervalle einzuordnen.",
            .french: "Déposez le fichier ici pour vérifier et catégoriser par intervalles.",
            .spanish: "Suelta el archivo aquí para revisar y clasificar en intervalos.",
            .portuguese: "Solte o arquivo aqui para revisar e categorizar em intervalos.",
            .italian: "Rilascia il file qui per revisionare e categorizzare negli intervalli.",
            .arabic: "أفلت الملف هنا للمراجعة والتصنيف إلى فترات زمنية.",
            .chinese: "将文件拖放到此处进行审查并分类到不同时间段。",
            .japanese: "ここにファイルをドロップして確認し、インターバルに分類します。",
            .korean: "여기에 파일을 드롭하여 검토하고 기간별로 분류하세요."
        ],
        "Drag tasks between intervals to organize": [
            .english: "Drag tasks between intervals to organize",
            .german: "Verschiebe Aufgaben per Drag & Drop zwischen den Intervallen",
            .french: "Glissez les tâches entre les intervalles pour les organiser",
            .spanish: "Arrastra tareas entre intervalos para organizarlas",
            .portuguese: "Arraste tarefas entre intervalos para organizar",
            .italian: "Trascina i compiti tra gli intervalli per organizzarli",
            .arabic: "اسحب المهام بين الفترات الزمنية لتنظيمها",
            .chinese: "在不同时间段之间拖放任务以进行整理",
            .japanese: "インターバル間でタスクをドラッグして整理する",
            .korean: "기간 사이로 작업을 드래그하여 정리하세요"
        ],
        "Suggest strong password": [
            .english: "Suggest strong password",
            .german: "Sicheres Passwort vorschlagen",
            .french: "Suggérer un mot de passe fort",
            .spanish: "Sugerir contraseña segura",
            .portuguese: "Sugerir senha forte",
            .italian: "Suggerisci password sicura",
            .arabic: "اقتراح كلمة مرور قوية",
            .chinese: "建议强密码",
            .japanese: "強力なパスワードを提案",
            .korean: "강력한 비밀번호 제안"
        ],
        "AutoFill with saved login": [
            .english: "AutoFill with saved login",
            .german: "Mit gespeichertem Login ausfüllen",
            .french: "Remplir automatiquement avec l'identifiant enregistré",
            .spanish: "Autocompletar con inicio de sesión guardado",
            .portuguese: "Preenchimento automático com login salvo",
            .italian: "Compila automaticamente con l'accesso salvato",
            .arabic: "الملء التلقائي باستخدام تسجيل الدخول المحفوظ",
            .chinese: "使用已保存的登录信息自动填充",
            .japanese: "保存されたログイン情報で自動入力",
            .korean: "저장된 로그인 정보로 자동 완성"
        ],
        "Launch at Login": [
            .english: "Launch at Login",
            .german: "Bei Systemstart öffnen",
            .french: "Ouvrir au démarrage",
            .spanish: "Abrir al iniciar sesión",
            .portuguese: "Abrir ao iniciar",
            .italian: "Apri all'avvio",
            .arabic: "تشغيل عند بدء التشغيل",
            .chinese: "登录时启动",
            .japanese: "ログイン時に起動",
            .korean: "로그인 시 시작"
        ],
        "Day Starts At": [
            .english: "Day Starts At",
            .german: "Tagesbeginn",
            .french: "Début de la journée",
            .spanish: "Comienzo del día",
            .portuguese: "Início do dia",
            .italian: "Inizio giornata",
            .arabic: "بداية اليوم",
            .chinese: "一天开始于",
            .japanese: "一日の始まり",
            .korean: "하루 시작 시간"
        ],
        "Week Starts On": [
            .english: "Week Starts On",
            .german: "Wochenbeginn",
            .french: "Début de la semaine",
            .spanish: "Comienzo de la semana",
            .portuguese: "Início da semana",
            .italian: "Inizio settimana",
            .arabic: "بداية الأسبوع",
            .chinese: "一周开始于",
            .japanese: "週の始まり",
            .korean: "주 시작 요일"
        ],
        "Monday": [
            .english: "Monday",
            .german: "Montag",
            .french: "Lundi",
            .spanish: "Lunes",
            .portuguese: "Segunda-feira",
            .italian: "Lunedì",
            .arabic: "الاثنين",
            .chinese: "周一",
            .japanese: "月曜日",
            .korean: "월요일"
        ],
        "Sunday": [
            .english: "Sunday",
            .german: "Sonntag",
            .french: "Dimanche",
            .spanish: "Domingo",
            .portuguese: "Domingo",
            .italian: "Domenica",
            .arabic: "الأحد",
            .chinese: "周日",
            .japanese: "日曜日",
            .korean: "일요일"
        ],
        "Export Data (JSON Backup)": [
            .english: "Export Data (JSON Backup)",
            .german: "Daten exportieren (JSON Backup)",
            .french: "Exporter les données (Sauvegarde JSON)",
            .spanish: "Exportar datos (Copia de seguridad JSON)",
            .portuguese: "Exportar dados (Backup JSON)",
            .italian: "Esporta dati (Backup JSON)",
            .arabic: "تصدير البيانات (نسخة احتياطية JSON)",
            .chinese: "导出数据（JSON 备份）",
            .japanese: "データをエクスポート（JSON バックアップ）",
            .korean: "데이터 내보내기 (JSON 백업)"
        ],
        "Data exported successfully!": [
            .english: "Data exported successfully!",
            .german: "Daten erfolgreich exportiert!",
            .french: "Données exportées avec succès !",
            .spanish: "¡Datos exportados con éxito!",
            .portuguese: "Dados exportados com sucesso!",
            .italian: "Dati esportati con successo!",
            .arabic: "تم تصدير البيانات بنجاح!",
            .chinese: "数据导出成功！",
            .japanese: "データが正常にエクスポートされました！",
            .korean: "데이터를 성공적으로 내보냈습니다!"
        ],
        "Interval Backup": [
            .english: "Interval Backup",
            .german: "Interval Backup",
            .french: "Sauvegarde Interval",
            .spanish: "Copia de seguridad de Interval",
            .portuguese: "Backup do Interval",
            .italian: "Backup di Interval",
            .arabic: "نسخة Interval الاحتياطية",
            .chinese: "Interval 备份",
            .japanese: "Interval バックアップ",
            .korean: "Interval 백업"
        ],
        "HABIT RHYTHMS": [
            .english: "HABIT RHYTHMS", .german: "GEWOHNHEITSRHYTHMEN", .french: "RYTHMES D'HABITUDES",
            .spanish: "RITMOS DE HÁBITOS", .portuguese: "RITMOS DE HÁBITOS", .italian: "RITMI DELLE ABITUDINI",
            .arabic: "إيقاعات العادات", .chinese: "习惯节奏", .japanese: "習慣のリズム", .korean: "습관 리듬"
        ],
        "A quiet look back at what you kept showing up for.": [
            .english: "A quiet look back at what you kept showing up for.", .german: "Ein ruhiger Rückblick auf das, wofür du drangeblieben bist.",
            .french: "Un regard calme sur ce que vous avez continué à faire.", .spanish: "Una mirada tranquila a aquello a lo que seguiste dedicándote.",
            .portuguese: "Um olhar tranquilo para aquilo a que continuaste a voltar.", .italian: "Uno sguardo sereno su ciò a cui hai continuato a dedicarti.",
            .arabic: "نظرة هادئة إلى ما واصلت الالتزام به.", .chinese: "静静回望你一直坚持的事情。", .japanese: "続けてきたことを静かに振り返ります。", .korean: "꾸준히 이어 온 일을 조용히 돌아봅니다."
        ],
        "No active habits yet.": [
            .english: "No active habits yet.", .german: "Noch keine aktiven Gewohnheiten.", .french: "Aucune habitude active.",
            .spanish: "Aún no hay hábitos activos.", .portuguese: "Ainda não há hábitos ativos.", .italian: "Nessuna abitudine attiva.",
            .arabic: "لا توجد عادات نشطة بعد.", .chinese: "还没有活跃的习惯。", .japanese: "アクティブな習慣はまだありません。", .korean: "활성 습관이 아직 없습니다."
        ],
        "CURRENT STREAK": [
            .english: "CURRENT STREAK", .german: "AKTUELLE SERIE", .french: "SÉRIE ACTUELLE", .spanish: "RACHA ACTUAL",
            .portuguese: "SEQUÊNCIA ATUAL", .italian: "SERIE ATTUALE", .arabic: "السلسلة الحالية", .chinese: "当前连续", .japanese: "現在の連続", .korean: "현재 연속"
        ],
        "THIS YEAR": [
            .english: "THIS YEAR", .german: "DIESES JAHR", .french: "CETTE ANNÉE", .spanish: "ESTE AÑO",
            .portuguese: "ESTE ANO", .italian: "QUEST'ANNO", .arabic: "هذا العام", .chinese: "今年", .japanese: "今年", .korean: "올해"
        ],
        "RHYTHM": [
            .english: "RHYTHM", .german: "RHYTHMUS", .french: "RYTHME", .spanish: "RITMO",
            .portuguese: "RITMO", .italian: "RITMO", .arabic: "الإيقاع", .chinese: "节奏", .japanese: "リズム", .korean: "리듬"
        ],
        "Daily": [
            .english: "Daily", .german: "Täglich", .french: "Quotidien", .spanish: "Diario", .portuguese: "Diário", .italian: "Giornaliero",
            .arabic: "يومي", .chinese: "每天", .japanese: "毎日", .korean: "매일"
        ],
        "Weekly": [
            .english: "Weekly", .german: "Wöchentlich", .french: "Hebdomadaire", .spanish: "Semanal", .portuguese: "Semanal", .italian: "Settimanale",
            .arabic: "أسبوعي", .chinese: "每周", .japanese: "毎週", .korean: "매주"
        ],
        "Monthly": [
            .english: "Monthly", .german: "Monatlich", .french: "Mensuel", .spanish: "Mensual", .portuguese: "Mensal", .italian: "Mensile",
            .arabic: "شهري", .chinese: "每月", .japanese: "毎月", .korean: "매월"
        ],
        "Every 2 weeks": [
            .english: "Every 2 weeks", .german: "Alle 2 Wochen", .french: "Toutes les 2 semaines", .spanish: "Cada 2 semanas", .portuguese: "A cada 2 semanas", .italian: "Ogni 2 settimane",
            .arabic: "كل أسبوعين", .chinese: "每两周", .japanese: "2週間ごと", .korean: "2주마다"
        ],
        "1 week": [
            .english: "1 week", .german: "1 Woche", .french: "1 semaine", .spanish: "1 semana", .portuguese: "1 semana", .italian: "1 settimana",
            .arabic: "أسبوع واحد", .chinese: "1周", .japanese: "1週間", .korean: "1주"
        ],
        "2 weeks": [
            .english: "2 weeks", .german: "2 Wochen", .french: "2 semaines", .spanish: "2 semanas", .portuguese: "2 semanas", .italian: "2 settimane",
            .arabic: "أسبوعان", .chinese: "2周", .japanese: "2週間", .korean: "2주"
        ],
        "Repeat every": [
            .english: "Repeat every", .german: "Wiederholen alle", .french: "Répéter toutes les", .spanish: "Repetir cada", .portuguese: "Repetir a cada", .italian: "Ripeti ogni",
            .arabic: "تكرار كل", .chinese: "重复间隔", .japanese: "繰り返し", .korean: "반복 간격"
        ],
        "Repeat on": [
            .english: "Repeat on", .german: "Wiederholen am", .french: "Répéter le", .spanish: "Repetir los", .portuguese: "Repetir em", .italian: "Ripeti il",
            .arabic: "التكرار في", .chinese: "重复日期", .japanese: "繰り返す曜日", .korean: "반복 요일"
        ],
        "Repeat on dates": [
            .english: "Repeat on dates", .german: "An diesen Tagen wiederholen", .french: "Répéter à ces dates", .spanish: "Repetir en estas fechas", .portuguese: "Repetir nestas datas", .italian: "Ripeti in queste date",
            .arabic: "التكرار في هذه الأيام", .chinese: "在这些日期重复", .japanese: "これらの日に繰り返す", .korean: "이 날짜에 반복"
        ],
        "On shorter months, the last available day is used.": [
            .english: "On shorter months, the last available day is used.", .german: "In kürzeren Monaten wird der letzte verfügbare Tag verwendet.", .french: "Dans les mois plus courts, le dernier jour disponible est utilisé.",
            .spanish: "En los meses más cortos, se usa el último día disponible.", .portuguese: "Nos meses mais curtos, usa-se o último dia disponível.", .italian: "Nei mesi più brevi viene usato l'ultimo giorno disponibile.",
            .arabic: "في الأشهر الأقصر، يُستخدم آخر يوم متاح.", .chinese: "在较短的月份中，将使用该月最后一天。", .japanese: "日数が少ない月は、その月の最終日に繰り返します。", .korean: "짧은 달에는 해당 월의 마지막 날에 반복합니다."
        ],
        "monthly": [
            .english: "monthly", .german: "monatlich", .french: "mensuel", .spanish: "mensual", .portuguese: "mensal", .italian: "mensile",
            .arabic: "شهري", .chinese: "每月", .japanese: "毎月", .korean: "매월"
        ],
        "Day of month": [
            .english: "Day of month", .german: "Tag des Monats", .french: "Jour du mois", .spanish: "Día del mes", .portuguese: "Dia do mês", .italian: "Giorno del mese",
            .arabic: "يوم من الشهر", .chinese: "每月几日", .japanese: "月の日付", .korean: "매월 날짜"
        ],
        "complete": [
            .english: "complete", .german: "erledigt", .french: "terminé", .spanish: "completado", .portuguese: "concluído", .italian: "completato",
            .arabic: "مكتمل", .chinese: "已完成", .japanese: "完了", .korean: "완료"
        ],
        "Dynamic Island & Live Activities": [
            .english: "Dynamic Island & Live Activities", .german: "Dynamic Island & Live-Aktivitäten", .french: "Dynamic Island et activités en direct",
            .spanish: "Dynamic Island y actividades en directo", .portuguese: "Dynamic Island e atividades ao vivo", .italian: "Dynamic Island e attività live",
            .arabic: "الجزيرة الديناميكية والأنشطة المباشرة", .chinese: "灵动岛与实时活动", .japanese: "Dynamic Islandとライブアクティビティ", .korean: "다이내믹 아일랜드 및 실시간 활동"
        ],
        "No Tasks": [
            .english: "No Tasks", .german: "Keine Aufgaben", .french: "Aucune tâche", .spanish: "Sin tareas", .portuguese: "Sem tarefas", .italian: "Nessuna attività",
            .arabic: "لا مهام", .chinese: "没有任务", .japanese: "タスクなし", .korean: "작업 없음"
        ],
        "No Habits": [
            .english: "No Habits", .german: "Keine Gewohnheiten", .french: "Aucune habitude", .spanish: "Sin hábitos", .portuguese: "Sem hábitos", .italian: "Nessuna abitudine",
            .arabic: "لا عادات", .chinese: "没有习惯", .japanese: "習慣なし", .korean: "습관 없음"
        ],
        // Guided onboarding. Additional languages live in OnboardingTranslations.swift.
        "GETTING STARTED": [.english: "GETTING STARTED", .german: "ERSTE SCHRITTE"],
        "GUIDE": [.english: "GUIDE", .german: "ANLEITUNG"],
        "Replay the tour": [.english: "Replay the tour", .german: "Einführung erneut ansehen"],
        "Skip onboarding": [.english: "Skip onboarding", .german: "Einführung überspringen"],
        "Skip tour": [.english: "Skip tour", .german: "Tour überspringen"],
        "Back": [.english: "Back", .german: "Zurück"],
        "Next": [.english: "Next", .german: "Weiter"],
        "Finish": [.english: "Finish", .german: "Fertig"],
        "Make space for what matters now.": [.english: "Make space for what matters now.", .german: "Schaffe Raum für das, was jetzt zählt."],
        "You can import later in Settings → Data & Import.": [.english: "You can import later in Settings → Data & Import.", .german: "Du kannst später unter Einstellungen → Daten & Import importieren."],
        "Choose a task": [.english: "Choose a task", .german: "Aufgabe auswählen"],
        "Migrate  /  Skip": [.english: "Migrate  /  Skip", .german: "Übernehmen  /  Überspringen"],
        "Example transition: choose a task, migrate, or skip": [.english: "Example transition: choose a task, migrate, or skip", .german: "Beispiel für einen Wechsel: Aufgabe auswählen, übernehmen oder überspringen"],
        "A home for every time horizon": [.english: "A home for every time horizon", .german: "Ein Platz für jeden Zeithorizont"],
        "Your plan runs from 1 Hour to 1 Year. Put what matters now at the top, and keep longer plans below.": [.english: "Your plan runs from 1 Hour to 1 Year. Put what matters now at the top, and keep longer plans below.", .german: "Dein Plan reicht von 1 Stunde bis 1 Jahr. Was jetzt wichtig ist, steht oben; langfristige Vorhaben weiter unten."],
        "Add and edit tasks": [.english: "Add and edit tasks", .german: "Aufgaben hinzufügen und bearbeiten"],
        "Use + beside an interval to add a task. Click or tap a task to edit its text whenever plans change.": [.english: "Use + beside an interval to add a task. Click or tap a task to edit its text whenever plans change.", .german: "Mit + neben einem Zeitraum fügst du eine Aufgabe hinzu. Klicke oder tippe darauf, um sie jederzeit zu bearbeiten."],
        "Move plans as they change": [.english: "Move plans as they change", .german: "Pläne verschieben"],
        "Drag tasks within an interval to reorder them, or into another interval to change when you plan to do them.": [.english: "Drag tasks within an interval to reorder them, or into another interval to change when you plan to do them.", .german: "Ziehe Aufgaben innerhalb eines Zeitraums, um sie neu anzuordnen, oder in einen anderen Zeitraum, wenn sich dein Plan ändert."],
        "Keep the longer view": [.english: "Keep the longer view", .german: "Den Überblick behalten"],
        "1 Week, 1 Month, and 1 Year give larger goals a home. Move an idea closer as it becomes something you can act on.": [.english: "1 Week, 1 Month, and 1 Year give larger goals a home. Move an idea closer as it becomes something you can act on.", .german: "1 Woche, 1 Monat und 1 Jahr geben größeren Zielen Platz. Verschiebe eine Idee nach oben, sobald du sie angehen kannst."],
        "Finish or remove a task": [.english: "Finish or remove a task", .german: "Aufgaben erledigen oder entfernen"],
        "Tick the dash when a task is done. Use × to move it to Recently Deleted. Below your lists you can restore a task, or clear it permanently.": [.english: "Tick the dash when a task is done. Use × to move it to Recently Deleted. Below your lists you can restore a task, or clear it permanently.", .german: "Markiere den Strich, wenn eine Aufgabe erledigt ist. Mit × verschiebst du sie zu Kürzlich gelöscht. Unter den Listen kannst du Aufgaben wiederherstellen oder endgültig löschen."],
        "Focus on just one thing": [.english: "Focus on just one thing", .german: "Konzentriere dich auf eine Sache"],
        "The viewfinder beside a task opens Deep Focus. The rest of the app fades away until you close it or press Escape.": [.english: "The viewfinder beside a task opens Deep Focus. The rest of the app fades away until you close it or press Escape.", .german: "Das Sucher-Symbol neben einer Aufgabe öffnet Deep Focus. Der Rest der App tritt zurück, bis du die Ansicht schließt oder Escape drückst."],
        "Plan each new interval": [.english: "Plan each new interval", .german: "Jeden neuen Zeitraum planen"],
        "At an hour, day, week, month, or year boundary, Interval asks which tasks should move into your next focus. Select what you want, or press Escape to skip. Unselected tasks stay where they are.": [.english: "At an hour, day, week, month, or year boundary, Interval asks which tasks should move into your next focus. Select what you want, or press Escape to skip. Unselected tasks stay where they are.", .german: "Beim Wechsel von Stunde, Tag, Woche, Monat oder Jahr fragt Interval, welche Aufgaben du mitnehmen möchtest. Wähle sie aus oder überspringe mit Escape. Nicht ausgewählte Aufgaben bleiben an ihrem Platz."],
        "Make room for habits": [.english: "Make room for habits", .german: "Platz für Gewohnheiten"],
        "Add a daily or weekly habit here. Tick it when done, postpone it for today, or drag it into 1 Hour when you want to focus on it.": [.english: "Add a daily or weekly habit here. Tick it when done, postpone it for today, or drag it into 1 Hour when you want to focus on it.", .german: "Füge hier eine tägliche oder wöchentliche Gewohnheit hinzu. Hake sie ab, verschiebe sie für heute oder ziehe sie in 1 Stunde, um dich darauf zu konzentrieren."],
        "See your rhythm": [.english: "See your rhythm", .german: "Deinen Rhythmus sehen"],
        "Habit Statistics shows streaks, yearly completions, and a calendar for each habit.": [.english: "Habit Statistics shows streaks, yearly completions, and a calendar for each habit.", .german: "Die Gewohnheitsstatistik zeigt Serien, Erledigungen im Jahr und einen Kalender für jede Gewohnheit."],
        "Keep flexible lists": [.english: "Keep flexible lists", .german: "Flexible Listen führen"],
        "Scratchpad is for notes and lists that do not need a time horizon. Create lists and items, then move an item into your main plan when it becomes actionable.": [.english: "Scratchpad is for notes and lists that do not need a time horizon. Create lists and items, then move an item into your main plan when it becomes actionable.", .german: "Im Scratchpad sammelst du Notizen und Listen ohne festen Zeitraum. Erstelle Listen und Einträge und verschiebe einen Eintrag in deinen Plan, sobald er ansteht."],
        "Share a list": [.english: "Share a list", .german: "Eine Liste teilen"],
        "Open a Scratchpad list and use its people button to share it. Shared lists stay separate from your interval tasks.": [.english: "Open a Scratchpad list and use its people button to share it. Shared lists stay separate from your interval tasks.", .german: "Öffne eine Scratchpad-Liste und teile sie über das Personen-Symbol. Geteilte Listen bleiben von deinen Aufgaben nach Zeiträumen getrennt."],
        "Find anything quickly": [.english: "Find anything quickly", .german: "Alles schnell finden"],
        "Search looks across intervals, habits, and lists. Press ⌘F or ⌘K to open it quickly.": [.english: "Search looks across intervals, habits, and lists. Press ⌘F or ⌘K to open it quickly.", .german: "Die Suche findet Aufgaben, Gewohnheiten und Listen. Mit ⌘F oder ⌘K öffnest du sie direkt."],
        "Search looks across intervals, habits, and lists. Tap the magnifying glass to find what you need.": [.english: "Search looks across intervals, habits, and lists. Tap the magnifying glass to find what you need.", .german: "Die Suche findet Aufgaben, Gewohnheiten und Listen. Tippe auf die Lupe, um etwas zu finden."],
        "Make Interval yours": [.english: "Make Interval yours", .german: "Interval anpassen"],
        "Settings holds language, habits, sound, notifications, and the start of your day and week. Your account also syncs your plans across signed-in devices.": [.english: "Settings holds language, habits, sound, notifications, and the start of your day and week. Your account also syncs your plans across signed-in devices.", .german: "In den Einstellungen findest du Sprache, Gewohnheiten, Ton, Mitteilungen und den Beginn deines Tages und deiner Woche. Dein Konto synchronisiert deine Pläne auf angemeldeten Geräten."],
        "Import whenever you like": [.english: "Import whenever you like", .german: "Jederzeit importieren"],
        "You can import from other apps later in Settings → Data & Import. You can also export a JSON backup here.": [.english: "You can import from other apps later in Settings → Data & Import. You can also export a JSON backup here.", .german: "Du kannst später unter Einstellungen → Daten & Import aus anderen Apps importieren und hier auch eine JSON-Sicherung exportieren."],
        "Stay on track anywhere": [.english: "Stay on track anywhere", .german: "Überall den Überblick behalten"],
        "Keep your 1 Hour tasks in the menu bar, choose whether Interval launches at login, and print or save your plan with ⌘P.": [.english: "Keep your 1 Hour tasks in the menu bar, choose whether Interval launches at login, and print or save your plan with ⌘P.", .german: "Zeige deine Aufgaben für 1 Stunde in der Menüleiste, starte Interval auf Wunsch bei der Anmeldung und drucke oder speichere deinen Plan mit ⌘P."],
        "Use Interval on your phone with widgets and, if enabled in Settings, Dynamic Island and Live Activities for your current hour.": [.english: "Use Interval on your phone with widgets and, if enabled in Settings, Dynamic Island and Live Activities for your current hour.", .german: "Nutze Interval auf dem iPhone mit Widgets und, wenn aktiviert, Dynamic Island und Live-Aktivitäten für deine aktuelle Stunde."],
        "You're ready": [.english: "You're ready", .german: "Du bist bereit"],
        "Start with one thing you want to do this hour. You can replay this tour any time from Settings.": [.english: "Start with one thing you want to do this hour. You can replay this tour any time from Settings.", .german: "Beginne mit einer Sache, die du in dieser Stunde erledigen möchtest. Du kannst diese Tour jederzeit in den Einstellungen erneut ansehen."],
        "DEEP FOCUS": [
            .english: "DEEP FOCUS", .german: "TIEFER FOKUS", .french: "CONCENTRATION", .spanish: "ENFOQUE PROFUNDO", .portuguese: "FOCO PROFUNDO", .italian: "FOCUS PROFONDO", .arabic: "تركيز عميق", .chinese: "深度专注", .japanese: "ディープフォーカス", .korean: "딥 포커스"
        ],
        "Add to 1 Hour": [
            .english: "Add to 1 Hour", .german: "Zu 1 Stunde hinzufügen", .french: "Ajouter à 1 heure", .spanish: "Añadir a 1 hora", .portuguese: "Adicionar a 1 hora", .italian: "Aggiungi a 1 ora", .arabic: "أضف إلى ساعة واحدة", .chinese: "添加到1小时", .japanese: "1時間に追加", .korean: "1시간에 추가"
        ],
        "No habits added yet. Click + New Habit to set daily, weekly, or monthly routines.": [
            .english: "No habits added yet. Click + New Habit to set daily, weekly, or monthly routines.", .german: "Noch keine Gewohnheiten. Klicke auf + Neue Gewohnheit, um tägliche, wöchentliche oder monatliche Routinen anzulegen.", .french: "Aucune habitude. Cliquez sur + Nouvelle habitude pour créer une routine quotidienne, hebdomadaire ou mensuelle.", .spanish: "Aún no hay hábitos. Haz clic en + Nuevo hábito para crear rutinas diarias, semanales o mensuales.", .portuguese: "Ainda não há hábitos. Clique em + Novo hábito para criar rotinas diárias, semanais ou mensais.", .italian: "Nessuna abitudine. Fai clic su + Nuova abitudine per creare routine giornaliere, settimanali o mensili.", .arabic: "لم تُضف عادات بعد. اضغط + عادة جديدة لإنشاء روتين يومي أو أسبوعي أو شهري.", .chinese: "尚未添加习惯。点击“+ 新习惯”设置每日、每周或每月例程。", .japanese: "習慣はまだありません。「+ 新しい習慣」から毎日、毎週、または毎月のルーティンを作成できます。", .korean: "아직 습관이 없습니다. + 새 습관을 눌러 매일, 매주 또는 매월 반복할 습관을 만드세요."
        ],
        "Your data could not be opened": [
            .english: "Your data could not be opened", .german: "Deine Daten konnten nicht geöffnet werden", .french: "Vos données n’ont pas pu être ouvertes", .spanish: "No se pudieron abrir tus datos", .portuguese: "Não foi possível abrir os seus dados", .italian: "Impossibile aprire i tuoi dati", .arabic: "تعذر فتح بياناتك", .chinese: "无法打开你的数据", .japanese: "データを開けませんでした", .korean: "데이터를 열 수 없습니다"
        ],
        "Changes are still pending": [
            .english: "Changes are still pending", .german: "Änderungen sind noch nicht gespeichert", .french: "Les modifications sont encore en attente", .spanish: "Los cambios siguen pendientes", .portuguese: "As alterações ainda estão pendentes", .italian: "Le modifiche sono ancora in sospeso", .arabic: "لا تزال التغييرات معلّقة", .chinese: "更改仍在等待保存", .japanese: "変更はまだ保留中です", .korean: "변경 사항이 아직 보류 중입니다"
        ],
        "Try Again": [.english: "Try Again", .german: "Erneut versuchen", .french: "Réessayer", .spanish: "Reintentar", .portuguese: "Tentar novamente", .italian: "Riprova", .arabic: "حاول مرة أخرى", .chinese: "重试", .japanese: "再試行", .korean: "다시 시도"],
        "Keep Working": [.english: "Keep Working", .german: "Weiterarbeiten", .french: "Continuer", .spanish: "Seguir trabajando", .portuguese: "Continuar", .italian: "Continua", .arabic: "متابعة العمل", .chinese: "继续使用", .japanese: "作業を続ける", .korean: "계속 작업"],
        "Sync Setup": [.english: "Sync Setup", .german: "Synchronisierung einrichten", .french: "Configurer la synchronisation", .spanish: "Configurar sincronización", .portuguese: "Configurar sincronização", .italian: "Configura sincronizzazione", .arabic: "إعداد المزامنة", .chinese: "同步设置", .japanese: "同期設定", .korean: "동기화 설정"],
        "Start Sync": [.english: "Start Sync", .german: "Synchronisierung starten", .french: "Démarrer la synchronisation", .spanish: "Iniciar sincronización", .portuguese: "Iniciar sincronização", .italian: "Avvia sincronizzazione", .arabic: "بدء المزامنة", .chinese: "开始同步", .japanese: "同期を開始", .korean: "동기화 시작"],
        "Sync code (e.g. your name)": [.english: "Sync code (e.g. your name)", .german: "Synchronisierungscode (z. B. dein Name)", .french: "Code de synchronisation (p. ex. votre nom)", .spanish: "Código de sincronización (p. ej., tu nombre)", .portuguese: "Código de sincronização (ex.: o seu nome)", .italian: "Codice di sincronizzazione (es. il tuo nome)", .arabic: "رمز المزامنة (مثل اسمك)", .chinese: "同步代码（例如你的名字）", .japanese: "同期コード（例：名前）", .korean: "동기화 코드(예: 이름)"],
        "Enter a sync code to link your devices.\nUse the same code on your Mac and iPhone.": [
            .english: "Enter a sync code to link your devices.\nUse the same code on your Mac and iPhone.", .german: "Gib einen Synchronisierungscode ein, um deine Geräte zu verbinden.\nVerwende auf Mac und iPhone denselben Code.", .french: "Saisissez un code pour relier vos appareils.\nUtilisez le même code sur votre Mac et votre iPhone.", .spanish: "Introduce un código para vincular tus dispositivos.\nUsa el mismo código en tu Mac y iPhone.", .portuguese: "Introduza um código para ligar os dispositivos.\nUse o mesmo código no Mac e no iPhone.", .italian: "Inserisci un codice per collegare i dispositivi.\nUsa lo stesso codice su Mac e iPhone.", .arabic: "أدخل رمز مزامنة لربط أجهزتك.\nاستخدم الرمز نفسه على Mac وiPhone.", .chinese: "输入同步代码以连接设备。\n在 Mac 和 iPhone 上使用相同代码。", .japanese: "同期コードを入力してデバイスを連携します。\nMacとiPhoneで同じコードを使用してください。", .korean: "동기화 코드를 입력해 기기를 연결하세요.\nMac과 iPhone에서 같은 코드를 사용하세요."
        ],
        "SELECT TIME": [
            .english: "SELECT TIME",
            .german: "UHRZEIT WÄHLEN",
            .french: "CHOISIR L'HEURE",
            .spanish: "SELECCIONAR HORA",
            .portuguese: "SELECIONAR HORA",
            .italian: "SELEZIONA ORA",
            .arabic: "اختر الوقت",
            .chinese: "选择时间",
            .japanese: "時間を選択",
            .korean: "시간 선택"
        ]
    ]
}

extension String {
    var localized: String {
        LocalizationManager.shared.string(for: self)
    }
}

extension NSNotification.Name {
    static let promptPasswordUpdate = NSNotification.Name("promptPasswordUpdate")
}
