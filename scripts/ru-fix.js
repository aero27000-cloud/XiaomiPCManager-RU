// Xiaomi PC Manager 6.0.2.47 — runtime Russian fix-up layer.
// Translates leftover Chinese fragments that the static web-bundle patch could not cover
// (mixed template fragments, cleaner-engine category names coming from native data, etc.).
(function () {
  'use strict';
  var MAP = [
    // --- long mixed sentences (whole-line leftovers) ---
    ['Нажмите “запускЗапись”按钮после，Пожалуйста, 持续朗读以выше文字直到ЗаписьГотово', 'Нажмите «Начать запись» и читайте текст выше, пока запись не будет готова'],
    ['镜像到Планшетч，选择Сейчас 笔记或Планшет作 Аудио输出Устройство', 'При зеркалировании на планшет выберите ноутбук или планшет как устройство вывода звука'],
    ['镜像到Планшетч，选择笔记或Планшет作 Аудио输出Устройство', 'При зеркалировании на планшет выберите ноутбук или планшет как устройство вывода звука'],
    ['镜像чСейчас Устройство（笔记）与Планшет Соотношение сторон экрана', 'Соотношение сторон экрана при зеркалировании ноутбука на планшет'],
    ['文字，系统便可识别您 语音。ЗаписьГотовопосле，便可立即享受超', 'текст — система распознаёт ваш голос. После завершения записи вы сразу получите'],
    ['地听到您 声音，而不受任何外界干扰。只需说一段20с左右', 'чётко слышать ваш голос без помех. Достаточно прочитать текст примерно за 20 секунд'],
    ['少环境噪音以及Другое声音 干扰，从而ОК保通话参与者能够清楚', 'уменьшить фоновый шум и другие помехи, чтобы участники разговора могли'],
    ['通信质量。在线выше会议期间，此功能可有效增强语音，还能减', 'качество связи. Во время онлайн-встреч функция усиливает голос и помогает'],
    ['欢迎使用目标语音追踪增强功能！此功能旨在进一步改善会议中', 'Добро пожаловать в функцию улучшения целевого голоса! Она помогает повысить'],
    ['在米家APP控制Ноутбук，实ч掌握Ноутбуксостояние', 'Управляйте ноутбуком в приложении Mi Home и следите за его состоянием'],
    ['在Планшет电脑，通过远程桌面控制Ноутбук', 'Управляйте ноутбуком с планшета или ПК через удалённый рабочий стол'],
    ['您可以在Планшет电脑使用“Пульт управления”APP，Пульт управленияНоутбук', 'Управляйте ноутбуком с планшета или ПК через приложение «Пульт управления»'],
    ['可УправлениеСеть XiaomiСохранить WLAN信息', 'Управление сетевым модулем Xiaomi и сохранение данных WLAN'],
    ['启动Сеть Xiaomi，将Ноутбук添加到米家，Пульт управленияНоутбук', 'Запустите сетевой модуль Xiaomi, добавьте ноутбук в Mi Home и управляйте им'],
    ['录入声纹после，Устройство可主动识别您 声音，有效过滤环境噪音', 'После записи голосового отпечатка устройство распознаёт ваш голос и эффективно отфильтровывает фоновый шум'],
    ['включить после，Поддерживает 手指直接操控Экран屏', 'после включения поддерживается управление экраном пальцем'],
    ['在屏幕вышеЭкранCaps Lock 触发Уведомление', 'Показывать уведомление при нажатии Caps Lock на экране'],
    ['在屏幕вышеЭкран数字Заблокировать键 触发Уведомление', 'Показывать уведомление при нажатии Num Lock на экране'],
    ['在屏幕вышеЭкран快捷键 触发Уведомление', 'Показывать уведомление при нажатии сочетаний клавиш'],
    ['СкачатьУстановить пульт ДУ客户端', 'Скачать и установить клиент пульта ДУ'],
    ['Установить并Открыть“Пульт управления”APP', 'Установить и открыть приложение «Пульт управления»'],
    ['Пожалуйста, 先添加Устройство到米家', 'Сначала добавьте устройство в Mi Home'],
    ['受Поддерживает ПланшетУстройство', 'Поддерживаемые устройства: планшеты'],
    ['连接Устройство，включить 精彩Подключить生活', 'Подключайте устройства — яркая жизнь с межсетевым взаимодействием'],
    ['此模式нижеБатарея将不会被充满，以延长Батарея寿命', 'В этом режиме батарея не заряжается полностью, что продлевает срок её службы'],
    ['会议期间优先保障会议网络，减少会议卡顿与延迟', 'Приоритет сети для встреч: меньше зависаний и задержек'],
    ['控制栏在Планшетвыше Экран位置', 'Расположение панели управления на экране планшета'],
    ['允许Пульт управления', 'Разрешить «Пульт управления»'],
    ['兼容模式操作步骤', 'Шаги режима совместимости'],
    ['Сейчас 网络：无', 'Текущая сеть: нет'],
    ['Управление模组网络', 'Управление сетью модуля'],
    ['模组网络Настройки', 'Настройки сети модуля'],
    ['更改模组网络', 'Сменить сеть модуля'],
    ['模组固件升级', 'Обновление прошивки модуля'],
    ['固件Управление', 'Управление прошивкой'],
    ['添加到米家', 'Добавить в Mi Home'],
    ['添加Устройство', 'Добавить устройство'],
    ['НоутбукУстройство', 'Ноутбук'],
    ['售после服务', 'Сервис и поддержка'],
    ['在Планшет左侧Экран', 'Слева от экрана планшета'],
    ['在Планшет右侧Экран', 'Справа от экрана планшета'],
    ['Сенсор板轻触Нажмите', 'Нажатие на тачпад'],
    ['轻触Сенсор板после触发Нажмите 操作', 'Действие при лёгком касании тачпада'],
    ['Сенсор板手势', 'Жесты тачпада'],
    ['Сенсор板', 'Тачпад'],
    ['屏幕与Экран', 'Экран и дисплей'],
    ['Xiaomi网络模组', 'Сеть Xiaomi'],
    ['网络模组', 'Сетевой модуль'],
    ['Аудио输出Устройство', 'Устройство вывода звука'],
    ['Высокий质量 通话体验。', 'высокое качество связи.'],
    ['兼容模式', 'Режим совместимости'],
    ['CapsLock通知', 'Уведомление CapsLock'],
    ['鲜艳（Native）', 'Яркий (Native)'],
    ['立即扫描', 'Сканировать'],
    ['立即查看', 'Посмотреть'],
    ['更改', 'Изменить'],
    ['до往', 'Перейти'],
    // --- cleaner page categories (come from native cleaner engine data) ---
    ['系统专清', 'Системная очистка'],
    ['临时文件', 'Временные файлы'],
    ['调试文件', 'Отладочные файлы'],
    ['日志文件', 'Файлы журналов'],
    ['历史访问记录', 'История посещений'],
    ['浏览器专清', 'Очистка браузеров'],
    ['IE缓存', 'Кэш IE'],
    ['常用软件专清', 'Очистка приложений'],
    ['一键清理', 'Очистить всё'],
    ['垃圾文件', 'мусорных файлов'],
    ['扫描中', 'Сканирование'],
    ['正在扫描', 'Сканирование'],
    ['扫描完成', 'Сканирование завершено'],
    // --- colour style options coming from native display data ---
    ['专业原色（推荐）', 'Проф. цвета (реком.)'],
    ['网页/办公（sRGB-D65）', 'Веб/офис (sRGB-D65)'],
    ['影视（P3-D65）', 'Видео (P3-D65)'],
    ['电子书模式', 'Электронная книга'],
    ['编程模式', 'Программирование'],
    ['颜色滤镜', 'Цветовой фильтр'],
    ['sRGB色域', 'Охват sRGB'],
    ['P3色域', 'Охват P3'],
    ['原色', 'Исходные цвета'],
    // --- hardware colour names that come from native device info ---
    ['白色', 'белый'],
    ['黑色', 'чёрный'],
    ['银色', 'серебристый'],
    ['灰色', 'серый'],
    ['蓝色', 'синий'],
    ['绿色', 'зелёный'],
    ['粉色', 'розовый'],
    ['金色', 'золотой'],
    ['紫色', 'фиолетовый'],
    ['橙色', 'оранжевый']
  ].sort(function (a, b) { return b[0].length - a[0].length; });

  var CJK = /[\u3400-\u9fff\uf900-\ufaff]/;
  // whole-node replacements for short values that come from native data
  // (must never be used as fragments: a single character like 无 would corrupt longer words)
  var EXACT = {
    '无': 'Нет',
    '无操作': 'Нет действия',
    '中': 'Средний'
  };
  var skipTag = { SCRIPT: 1, STYLE: 1, NOSCRIPT: 1, TEXTAREA: 1 };
  function fixText(s) {
    if (!s) return s;
    var trimmed = s.trim();
    if (Object.prototype.hasOwnProperty.call(EXACT, trimmed)) return EXACT[trimmed];
    if (!CJK.test(s)) return s;
    for (var i = 0; i < MAP.length; i++) {
      if (s.indexOf(MAP[i][0]) !== -1) s = s.split(MAP[i][0]).join(MAP[i][1]);
    }
    return s;
  }
  function processNode(node) {
    if (node.nodeType === 3) {
      var v = node.nodeValue;
      if (v && CJK.test(v)) { var nv = fixText(v); if (nv !== v) node.nodeValue = nv; }
      return;
    }
    if (node.nodeType !== 1) return;
    if (skipTag[node.tagName]) return;
    // attributes that may show Chinese
    ['title', 'placeholder', 'aria-label', 'alt'].forEach(function (a) {
      var val = node.getAttribute && node.getAttribute(a);
      if (val && CJK.test(val)) { var nv = fixText(val); if (nv !== val) node.setAttribute(a, nv); }
    });
    var w = document.createTreeWalker(node, NodeFilter.SHOW_TEXT, null, false), t;
    while ((t = w.nextNode())) { var v = t.nodeValue; if (v && CJK.test(v)) { var nv = fixText(v); if (nv !== v) t.nodeValue = nv; } }
  }
  // Home page: the "Ускорение ПК" and "Драйверы" cards are plain divs in the stock app
  // (they only show a small action link when optimizations are available), so clicking
  // the card itself does nothing. Make the whole card open its section.
  var CLICK_TABS = { 'Ускорение ПК': 'speedup', 'Драйверы': 'driver' };
  function enhanceCards() {
    var cards = document.querySelectorAll('[class*="bottom-card"]');
    for (var i = 0; i < cards.length; i++) {
      var c = cards[i];
      if (c.getAttribute('data-ru-click')) continue;
      var titleEl = c.querySelector('[class*="card-title"]');
      if (!titleEl) continue;
      var tab = CLICK_TABS[(titleEl.textContent || '').trim()];
      if (!tab) continue;
      c.setAttribute('data-ru-click', tab);
      c.style.cursor = 'pointer';
      c.addEventListener('click', function (ev) {
        // leave real buttons / links inside the card alone
        var a = ev.target;
        while (a && a !== this) {
          if (a.tagName === 'BUTTON' || a.tagName === 'A' || (a.getAttribute && a.getAttribute('role') === 'button')) return;
          a = a.parentElement;
        }
        location.hash = '#/setting?tab=' + this.getAttribute('data-ru-click');
      });
    }
  }
  // Drivers page, scan-in-progress screen: the blue pill next to the title is an inline SVG
  // image with the Chinese text "官方驱动支持" drawn as vector outlines (not DOM text).
  // Swap it for a Russian badge of the same height.
  var SCAN_BADGE = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(
    '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="28" viewBox="0 0 128 28">' +
    '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5B9BFF"/><stop offset="1" stop-color="#3D7BFF"/></linearGradient></defs>' +
    '<rect width="128" height="28" rx="14" fill="url(#g)"/>' +
    '<text x="64" y="19" text-anchor="middle" font-family="MiSans, Segoe UI, Arial, sans-serif" font-size="13" font-weight="600" fill="#ffffff">Драйверы Xiaomi</text></svg>');
  function fixScanBadge() {
    var imgs = document.querySelectorAll('img[class*="driver-scan__icon"]');
    for (var i = 0; i < imgs.length; i++) {
      var img = imgs[i];
      if (img.getAttribute('data-ru-badge')) continue;
      var src = img.getAttribute('src') || '';
      if (src.indexOf('data:image/svg+xml') !== 0) continue;
      img.setAttribute('data-ru-badge', '1');
      img.src = SCAN_BADGE;
      img.style.width = '128px';
      img.style.height = '28px';
    }
  }
  // Hotkey guide (Справка по горячим клавишам): the Insert/Delete key names share generic
  // words ("插入"/"删除") with ordinary buttons, so only rename them inside the key list.
  function fixKeyNames() {
    var items = document.querySelectorAll('[class*="osd-list-item"]');
    for (var i = 0; i < items.length; i++) {
      var el = items[i];
      if (el.getAttribute('data-ru-key')) continue;
      var w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT, null, false), t;
      while ((t = w.nextNode())) {
        if ((t.nodeValue || '').trim() === 'Удалить') {
          t.nodeValue = t.nodeValue.replace('Удалить', 'Delete');
          el.setAttribute('data-ru-key', '1');
        }
      }
    }
  }
  function refreshExtra() { enhanceCards(); fixScanBadge(); fixKeyNames(); }
  function runAll() { if (document.body) { processNode(document.body); refreshExtra(); } }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', runAll);
  else runAll();
  [300, 1000, 2500, 5000].forEach(function (ms) { setTimeout(runAll, ms); });
  try {
    var mo = new MutationObserver(function (muts) {
      for (var i = 0; i < muts.length; i++) {
        var m = muts[i];
        if (m.type === 'childList') { for (var j = 0; j < m.addedNodes.length; j++) processNode(m.addedNodes[j]); }
        else if (m.type === 'characterData') processNode(m.target);
      }
      refreshExtra();
    });
    mo.observe(document.documentElement, { childList: true, subtree: true, characterData: true });
  } catch (e) {}
})();
