// custom.js — auxiliares de acessibilidade e foco.
// Sem dependencias externas (ambiente de intranet).

(function () {
  "use strict";

  function hideInitialLoader() {
    var overlay = document.querySelector("#app-loading-overlay");
    if (!overlay || overlay.classList.contains("is-hidden")) {
      return;
    }

    overlay.classList.add("is-hidden");

    window.setTimeout(function () {
      if (overlay && overlay.parentNode) {
        overlay.parentNode.removeChild(overlay);
      }
    }, 300);
  }

  document.addEventListener("DOMContentLoaded", function () {
    // Skip-link: move o foco para o conteudo principal ao ativar.
    var skip = document.querySelector(".skip-link");
    if (skip) {
      skip.addEventListener("click", function (e) {
        var target = document.querySelector("#main-content");
        if (target) {
          e.preventDefault();
          target.setAttribute("tabindex", "-1");
          target.focus();
        }
      });
    }

    // Inicializa tooltips nativos do Bootstrap nos icones "i" dos KPIs.
    if (window.bootstrap && window.bootstrap.Tooltip) {
      document
        .querySelectorAll('[data-bs-toggle="tooltip"]')
        .forEach(function (el) {
          new window.bootstrap.Tooltip(el);
        });
    }
  });

  document.addEventListener("shiny:idle", hideInitialLoader, { once: true });
  window.addEventListener("load", function () {
    window.setTimeout(hideInitialLoader, 1200);
  }, { once: true });
})();
