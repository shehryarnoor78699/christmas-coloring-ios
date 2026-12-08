(function () {
  'use strict';

  const FREE_IDS = new Set(['drawing_001', 'drawing_002', 'drawing_003', 'drawing_004', 'drawing_005']);
  let isPro = false;
  let prices = {};

  function postStore(msg) {
    try { window.webkit?.messageHandlers?.xmasStore?.postMessage(msg); } catch {}
  }

  window.XmasV2Bridge = {
    sync: function (data) {
      if (!data) return;
      isPro = !!data.isPro;
      if (data.prices) prices = data.prices;
    },
    notify: function (msg) {
      if (window.App && typeof window.App.showToast === 'function') window.App.showToast(msg);
      else alert(msg);
    }
  };

  function showChristmasProModal(reason) {
    const ov = document.querySelector('#modal-overlay');
    if (!ov) return;
    // Parent Gate first (Apple Kids Category Guideline 1.3 compliance)
    const a = Math.floor(Math.random() * 5) + 4;
    const b = Math.floor(Math.random() * 4) + 3;
    ov.classList.remove('hidden');
    ov.innerHTML = `
      <div style="background:#fffbf5;border-radius:22px;padding:22px;max-width:340px;margin:auto;text-align:center;color:#1f2937;border:2px solid #d4af37;">
        <div style="font-size:11px;font-weight:800;color:#991b1b;letter-spacing:0.06em;">PARENTS ONLY · KIDS SAFE</div>
        <h3 style="margin:6px 0 8px;font-size:19px;">Unlock Christmas Studio Pro</h3>
        <p style="font-size:12.5px;color:#4b5563;margin:0 0 12px;">${reason || '5 festive drawings are free! Ask a parent to unlock all 300 pages, Glitter, Stickers & Greeting Cards.'}</p>
        <div style="background:#fef3c7;border-radius:12px;padding:10px;margin-bottom:12px;">
          <div style="font-size:12px;font-weight:700;margin-bottom:6px;">Parent Gate: What is ${a} + ${b}?</div>
          <input id="xmas-gate-ans" type="number" inputmode="numeric" placeholder="Answer" style="width:100px;padding:7px;border-radius:8px;border:1px solid #d1d5db;text-align:center;font-size:15px;font-weight:700;">
        </div>
        <button id="xmas-gate-go" style="width:100%;border:0;border-radius:12px;padding:11px;background:#991b1b;color:#fff;font-weight:800;font-size:13.5px;cursor:pointer;margin-bottom:8px;">Continue to Pro Options</button>
        <button id="xmas-gate-close" style="width:100%;border:1px solid #d1d5db;border-radius:12px;padding:9px;background:#fff;color:#374151;font-weight:700;cursor:pointer;">Back to 5 Free Drawings</button>
      </div>
    `;
    ov.querySelector('#xmas-gate-close').onclick = () => ov.classList.add('hidden');
    ov.querySelector('#xmas-gate-go').onclick = () => {
      const val = Number(ov.querySelector('#xmas-gate-ans').value);
      if (val !== a + b) {
        ov.querySelector('#xmas-gate-ans').style.borderColor = '#dc2626';
        return;
      }
      renderStorePaywall(ov);
    };
  }

  function renderStorePaywall(ov) {
    ov.innerHTML = `
      <div style="background:linear-gradient(135deg,#7f1d1d,#14532d);border-radius:22px;padding:20px;max-width:350px;margin:auto;color:#fff;border:2px solid #facc15;">
        <div style="font-size:10.5px;font-weight:800;color:#fde047;letter-spacing:0.06em;">100% AD-FREE · ALL-ACCESS PRO</div>
        <h3 style="margin:4px 0 8px;font-size:21px;">Christmas Studio Pro</h3>
        <ul style="margin:0 0 14px;padding-left:18px;font-size:12.5px;line-height:1.55;color:#fef3c7;">
          <li>All <b>300 Christmas Vector Drawings</b> (20 Categories)</li>
          <li><b>Magic Glitter</b>, Neon Glow &amp; Pattern Fills</li>
          <li><b>12 Holiday Stickers</b> &amp; Rainbow Scratch Art</li>
          <li><b>Greeting Card Maker</b> &amp; Printable PDF Book</li>
        </ul>
        <button data-pid="christmas_pro_weekly" style="width:100%;border:0;border-radius:12px;padding:11px;background:#facc15;color:#1f2937;font-weight:800;font-size:13px;cursor:pointer;margin-bottom:7px;">Weekly · ${prices.christmas_pro_weekly || '$2.99'} / wk (3-Day Free Trial)</button>
        <button data-pid="christmas_pro_monthly" style="width:100%;border:0;border-radius:12px;padding:11px;background:#ffffff;color:#1f2937;font-weight:800;font-size:13px;cursor:pointer;margin-bottom:7px;">Monthly · ${prices.christmas_pro_monthly || '$4.99'} / mo</button>
        <button data-pid="christmas_pro_lifetime" style="width:100%;border:0;border-radius:12px;padding:11px;background:#22c55e;color:#052e16;font-weight:800;font-size:13px;cursor:pointer;margin-bottom:10px;">Lifetime All-Access · ${prices.christmas_pro_lifetime || '$6.99'} Once</button>
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <button id="xmas-restore" style="border:0;background:transparent;color:#fde047;text-decoration:underline;font-size:12px;font-weight:700;cursor:pointer;">Restore Purchases</button>
          <button id="xmas-pay-close" style="border:0;background:rgba(255,255,255,0.18);color:#fff;border-radius:8px;padding:6px 12px;font-size:12px;font-weight:700;cursor:pointer;">Close</button>
        </div>
      </div>
    `;
    ov.querySelectorAll('[data-pid]').forEach(b => {
      b.onclick = () => postStore({ action: 'buy', productId: b.dataset.pid });
    });
    ov.querySelector('#xmas-restore').onclick = () => postStore({ action: 'restore' });
    ov.querySelector('#xmas-pay-close').onclick = () => ov.classList.add('hidden');
  }

  // Gate non-free drawings & premium studio screens cleanly
  function installHooks() {
    postStore({ action: 'sync' });
    if (window.App && typeof window.App.openDrawing === 'function') {
      const origOpen = window.App.openDrawing;
      window.App.openDrawing = function (id) {
        if (!isPro && id && !FREE_IDS.has(id)) {
          showChristmasProModal('Pages 1–5 are free! Unlock Christmas Studio Pro to color all 300 holiday pages.');
          return;
        }
        return origOpen.apply(this, arguments);
      };
    }
    if (window.App && typeof window.App.navigate === 'function') {
      const origNav = window.App.navigate;
      window.App.navigate = function (screen) {
        if (!isPro && ['scratch_art', 'card_maker', 'pdf_builder'].includes(screen)) {
          showChristmasProModal('Scratch Art, Greeting Cards & Printable PDF Books are included in Christmas Studio Pro.');
          return;
        }
        return origNav.apply(this, arguments);
      };
    }
    if (window.App) window.App.openProPaywall = () => showChristmasProModal();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', installHooks);
  else installHooks();
})();
