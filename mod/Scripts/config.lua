-- DGRenameExterminator 配置
-- 改完保存，重开游戏生效（UE4SS 只在启动时读一次）

return {
    -- 总开关
    enabled              = true,

    -- 要替换的词（原文）
    search_text          = "灭杀员",

    -- 替换成什么
    replace_text         = "管理员",

    -- 替换模式："word" = 只把 search_text 这个词换掉，句子其他部分保留；"full" = 整句换成 replace_text
    replace_mode         = "word",

    -- 是否区分大小写（中文无所谓，留着给英文用）
    case_sensitive       = false,

    -- 只记录不替换：第一次用先设 true，进游戏看日志里能读到哪些文本
    dry_run              = false,

    -- 扫描间隔（毫秒）。越小反应越快，越大越省性能
    scan_interval_ms     = 1500,

    -- 单个 TextBlock 文本太长就跳过（避免误伤整段剧情文本）
    max_text_length      = 200,

    -- 调试日志：把扫描到的每条文本都写进 UE4SS.log
    debug                = true,
}
