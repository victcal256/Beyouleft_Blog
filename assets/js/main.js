// Beyouleft_Blog · 极简脚本
// 只做两件事：页脚年份、站外链接在新窗口打开。

(function () {
  "use strict";

  var year = String(new Date().getFullYear());
  var slots = document.querySelectorAll("[data-year]");
  for (var i = 0; i < slots.length; i++) {
    slots[i].textContent = year;
  }

  var links = document.querySelectorAll("article a[href^='http']");
  for (var j = 0; j < links.length; j++) {
    links[j].setAttribute("target", "_blank");
    links[j].setAttribute("rel", "noopener");
  }
})();
