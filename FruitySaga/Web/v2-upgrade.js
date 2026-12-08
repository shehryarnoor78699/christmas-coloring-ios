(function () {
  'use strict';

  const isNative = !!(window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.fruityStore);

  function getSave() {
    try { if (typeof saved !== 'undefined' && saved) return saved; } catch {}
    if (!window._fallbackSave) window._fallbackSave = { version: 2, current: 1, completed: {}, wallet: { coins: 150, claimed: {} } };
    return window._fallbackSave;
  }

  function getGame() {
    try { if (typeof game !== 'undefined' && game) return game; } catch {}
    return null;
  }

  // 1. Speed & Zero-Lag Upgrades ("slow na hu")
  if (window.FruitMotion) {
    window.FruitMotion.wave = function (chain) {
      return { clear: chain > 2 ? 155 : 135, fall: chain > 2 ? 175 : 155, settle: 0 };
    };
    window.FruitMotion.visibleWaves = 6;
  }

  if (typeof window.particles === 'function') {
    window.particles = function (indices) {
      const box = document.querySelector('#particles');
      const g = getGame();
      if (!box || !g) return;
      const palette = g.config.fruits.map(i => window.FruitCampaign.FRUITS[i].color);
      for (const i of indices.slice(0, 6)) {
        for (let j = 0; j < 2; j++) {
          const p = document.createElement('i');
          p.className = 'particle';
          p.style.cssText = `left:${7 + (i % 8 + 0.5) * 10.8}%;top:${7 + (Math.floor(i / 8) + 0.5) * 10.8}%;--x:${Math.random() * 64 - 32}px;--y:${Math.random() * 68 - 44}px;--color:${palette[(i + j) % palette.length]}`;
          box.append(p);
          setTimeout(() => p.remove(), 520);
        }
      }
    };
  }

  // 2. Monetization & VIP State
  const MON_KEY = 'fruity_saga_v2_monetization';
  let mon = { vip: false, noAds: false, starterBought: false, hearts: 5, nextHeartAt: 0, levelsSinceAd: 0, prices: {} };
  try {
    const raw = JSON.parse(localStorage.getItem(MON_KEY) || 'null');
    if (raw && typeof raw === 'object') mon = { ...mon, ...raw };
  } catch {}

  function saveMon() {
    try { localStorage.setItem(MON_KEY, JSON.stringify(mon)); } catch {}
    syncUi();
  }

  const initSave = getSave();
  if (window.FruitPlayer && initSave) {
    const w = window.FruitPlayer.wallet(initSave);
    if (!w.v2BonusGiven) {
      w.coins = Math.max(w.coins, 150);
      w.v2BonusGiven = true;
      if (typeof window.store === 'function') window.store();
    }
  }

  function hasNoAds() { return mon.vip || mon.noAds; }

  function regenHearts() {
    if (mon.vip) { mon.hearts = 5; mon.nextHeartAt = 0; return; }
    if (mon.hearts < 5 && mon.nextHeartAt > 0 && Date.now() >= mon.nextHeartAt) {
      const gained = Math.floor((Date.now() - mon.nextHeartAt) / (20 * 60 * 1000)) + 1;
      mon.hearts = Math.min(5, mon.hearts + gained);
      mon.nextHeartAt = mon.hearts >= 5 ? 0 : Date.now() + 20 * 60 * 1000;
      saveMon();
    }
  }

  function spendHeart() {
    if (mon.vip) return true;
    regenHearts();
    if (mon.hearts <= 0) return false;
    mon.hearts--;
    if (mon.hearts < 5 && !mon.nextHeartAt) mon.nextHeartAt = Date.now() + 20 * 60 * 1000;
    saveMon();
    return true;
  }

  function syncUi() {
    regenHearts();
    document.body.classList.toggle('fs-no-ads', hasNoAds() || isNative);
    const heartText = mon.vip ? '∞' : (mon.hearts + ' / 5');
    const lb = document.querySelector('#life-balance');
    if (lb) lb.textContent = heartText;
    const ml = document.querySelector('#menu-lives');
    if (ml) ml.textContent = mon.vip ? '∞' : String(mon.hearts);
    const mlSmall = document.querySelector('#menu-life-button small');
    if (mlSmall) mlSmall.textContent = mon.vip ? 'VIP Unlimited' : 'Hearts';
    const rSmall = document.querySelector('#open-lives small');
    if (rSmall) rSmall.textContent = mon.vip ? 'VIP UNLIMITED' : 'HEARTS';

    document.querySelectorAll('.fs-vip-pill').forEach(btn => {
      btn.classList.toggle('is-vip', mon.vip);
      btn.innerHTML = mon.vip ? '<span>★</span> VIP Active' : '<span>★</span> VIP &amp; Shop';
    });
  }

  // Hook showHome / enterGame so native AdMob Banner hides immediately during gameplay!
  function notifyNativeHome(isHome) {
    if (isNative && window.webkit.messageHandlers.fruityAds) {
      window.webkit.messageHandlers.fruityAds.postMessage({ action: 'setHome', home: !!isHome });
    }
  }

  const origShowHome = window.showHome;
  if (typeof origShowHome === 'function') {
    window.showHome = function () {
      origShowHome.apply(this, arguments);
      notifyNativeHome(true);
      syncUi();
    };
  }

  const origEnterGame = window.enterGame;
  if (typeof origEnterGame === 'function') {
    window.enterGame = function () {
      origEnterGame.apply(this, arguments);
      notifyNativeHome(false);
      syncUi();
    };
  }

  // Native Bridge Callbacks
  window.FruityNativeBridge = {
    syncStore: function (data) {
      if (!data) return;
      mon.vip = !!data.vip;
      mon.noAds = !!data.noAds;
      mon.starterBought = !!data.starterBought;
      if (data.prices) mon.prices = data.prices;
      if (mon.vip) mon.hearts = 5;
      saveMon();
      if (typeof window.update === 'function') window.update();
      if (typeof window.refreshMenu === 'function') window.refreshMenu();
    },
    grantCoins: function (amount) {
      const sv = getSave();
      window.FruitPlayer.wallet(sv).coins += Number(amount || 0);
      if (typeof window.store === 'function') window.store();
      if (typeof window.update === 'function') window.update();
      if (typeof window.refreshMenu === 'function') window.refreshMenu();
    },
    grantStarter: function () {
      const sv = getSave();
      window.FruitPlayer.wallet(sv).coins += 500;
      const a = window.FruitAdventure.ensure(sv);
      ['seed', 'glide', 'firefly', 'vine'].forEach(k => a.boosters[k] = Math.min(99, (a.boosters[k] || 0) + 3));
      a.toolCharges.shuffle = Math.min(99, (a.toolCharges.shuffle || 0) + 5);
      if (typeof window.store === 'function') window.store();
      if (typeof window.update === 'function') window.update();
      if (typeof window.refreshMenu === 'function') window.refreshMenu();
    },
    notify: function (msg) {
      const dlg = document.querySelector('#modal');
      if (dlg && dlg.open) dlg.close();
      if (typeof window.toast === 'function') window.toast(msg, 2000);
    }
  };

  function injectButtons() {
    const menuActions = document.querySelector('.menu-top-actions');
    if (menuActions && !menuActions.querySelector('.fs-vip-pill')) {
      const b = document.createElement('button');
      b.className = 'fs-vip-pill';
      b.type = 'button';
      b.onclick = () => window.openVipShopModal();
      menuActions.prepend(b);
    }
    const topNav = document.querySelector('.topnav');
    if (topNav && !topNav.querySelector('.fs-vip-pill')) {
      const b = document.createElement('button');
      b.className = 'fs-vip-pill';
      b.type = 'button';
      b.onclick = () => window.openVipShopModal();
      topNav.prepend(b);
    }

    if (!isNative && !document.querySelector('.fs-home-ad-banner')) {
      const banner = document.createElement('div');
      banner.className = 'fs-home-ad-banner';
      banner.innerHTML = `
        <span class="fs-ad-badge">ADMOB BANNER</span>
        <div class="fs-ad-copy">
          <strong>AdMob Banner · Home &amp; Map Only</strong>
          <small>Unit: .../9590628448 · Hidden during gameplay</small>
        </div>
        <button type="button" class="fs-ad-remove">No Ads</button>
      `;
      banner.querySelector('.fs-ad-remove').onclick = () => window.openVipShopModal();
      document.body.appendChild(banner);
    }
    syncUi();
    if (isNative) {
      window.webkit.messageHandlers.fruityStore.postMessage({ action: 'sync' });
      notifyNativeHome(document.body.dataset.home !== 'false');
    }
  }

  function buyProduct(pid, simCallback) {
    if (isNative) {
      window.webkit.messageHandlers.fruityStore.postMessage({ action: 'buy', productId: pid });
    } else if (simCallback) {
      simCallback();
    }
  }

  window.openVipShopModal = function (contextMsg) {
    const sv = getSave();
    const coins = window.FruitPlayer ? window.FruitPlayer.wallet(sv).coins : 0;
    const p = mon.prices || {};
    const html = `
      <div class="fs-shop-wrap">
        <div class="fs-shop-hero">
          <div class="eyebrow">FRUITY SAGA VIP PASS · STOREKIT 2</div>
          <h2>Play Smooth. Zero Ads.</h2>
          ${contextMsg ? `<p style="color:#fde68a;font-size:12px;margin:2px 0 6px;">${contextMsg}</p>` : ''}
          <ul>
            <li><strong>Unlimited Hearts (∞)</strong> — never wait 20 mins to retry</li>
            <li><strong>100% Ad-Free</strong> — removes Home Banner &amp; Interstitials</li>
            <li><strong>2× Level Coins</strong> + <strong>Daily Booster Pack</strong></li>
          </ul>
          <div class="fs-vip-plans">
            <button type="button" class="fs-plan-btn" id="buy-vip-week">${mon.vip ? 'VIP Active ✓' : 'Weekly · ' + (p.fruity_vip_weekly || '$1.99') + ' / wk'}</button>
            <button type="button" class="fs-plan-btn monthly" id="buy-vip-month">${mon.vip ? 'VIP Active ✓' : 'Monthly · ' + (p.fruity_vip_monthly || '$4.99') + ' / mo'}</button>
          </div>
        </div>

        <div class="fs-iap-grid">
          <div class="fs-iap-card">
            <div>
              <strong>Remove Ads Forever</strong>
              <small>Removes Banner &amp; between-level Interstitial ads permanently</small>
            </div>
            <button type="button" class="fs-buy-btn ${hasNoAds() ? 'owned' : ''}" id="buy-noads">${hasNoAds() ? 'Owned ✓' : (p.fruity_remove_ads || '$2.99')}</button>
          </div>

          <div class="fs-iap-card">
            <div>
              <strong>Orchard Starter Pack</strong>
              <small>500 Coins + 3× All 4 Boosters + 5 Free Shuffles</small>
            </div>
            <button type="button" class="fs-buy-btn ${mon.starterBought ? 'owned' : ''}" id="buy-starter">${mon.starterBought ? 'Claimed ✓' : (p.fruity_starter_pack || '$1.99')}</button>
          </div>

          <div class="fs-iap-card">
            <div>
              <strong>Golden Coin Chest (1,500 Coins)</strong>
              <small>Buy extra +5 Moves, Boosters &amp; Orchard upgrades</small>
            </div>
            <button type="button" class="fs-buy-btn" id="buy-coins">${p.fruity_coins_1500 || '$4.99'}</button>
          </div>

          <div class="fs-iap-card" style="background:#f3fbf5;border-color:#bce3c6;">
            <div>
              <strong>Refill 5 Hearts Now (With Coins)</strong>
              <small>You have <b>${coins}</b> coins · Costs 80 coins</small>
            </div>
            <button type="button" class="fs-buy-btn" id="buy-hearts-coins">${mon.hearts >= 5 || mon.vip ? 'Full ✓' : '80 Coins'}</button>
          </div>
        </div>

        <div class="fs-shop-foot">
          <span>Hearts: <b>${mon.vip ? '∞' : mon.hearts + '/5'}</b> · Coins: <b>${coins}</b></span>
          <button type="button" class="fs-restore-link" id="fs-restore-iap">Restore Purchases</button>
        </div>
      </div>
    `;

    if (typeof window.showDialog === 'function') window.showDialog(html);

    const dlg = document.querySelector('#modal');
    const closeAfter = (msg) => {
      saveMon();
      if (typeof window.update === 'function') window.update();
      if (typeof window.refreshMenu === 'function') window.refreshMenu();
      if (dlg && dlg.open) dlg.close();
      if (typeof window.toast === 'function') window.toast(msg, 1800);
    };

    const activateVip = () => {
      mon.vip = true;
      mon.noAds = true;
      mon.hearts = 5;
      window.FruityNativeBridge.grantStarter();
      closeAfter('Fruity VIP Pass Activated! Unlimited Hearts & Zero Ads ✓');
    };
    const btnW = document.querySelector('#buy-vip-week');
    const btnM = document.querySelector('#buy-vip-month');
    if (btnW) btnW.onclick = () => buyProduct('fruity_vip_weekly', activateVip);
    if (btnM) btnM.onclick = () => buyProduct('fruity_vip_monthly', activateVip);

    const btnNoAds = document.querySelector('#buy-noads');
    if (btnNoAds) btnNoAds.onclick = () => {
      if (hasNoAds()) return;
      buyProduct('fruity_remove_ads', () => { mon.noAds = true; closeAfter('All Ads Removed Forever ✓'); });
    };

    const btnStarter = document.querySelector('#buy-starter');
    if (btnStarter) btnStarter.onclick = () => {
      if (mon.starterBought) return;
      buyProduct('fruity_starter_pack', () => {
        mon.starterBought = true;
        window.FruityNativeBridge.grantStarter();
        closeAfter('Starter Pack Added: +500 Coins & 12 Boosters ✓');
      });
    };

    const btnCoins = document.querySelector('#buy-coins');
    if (btnCoins) btnCoins.onclick = () => {
      buyProduct('fruity_coins_1500', () => {
        window.FruityNativeBridge.grantCoins(1500);
        closeAfter('+1,500 Golden Coins Added ✓');
      });
    };

    const btnHeartsCoins = document.querySelector('#buy-hearts-coins');
    if (btnHeartsCoins) btnHeartsCoins.onclick = () => {
      if (mon.vip || mon.hearts >= 5) return;
      if (!window.FruitPlayer.spend(sv, 80)) {
        if (typeof window.toast === 'function') window.toast('Need 80 coins — get Golden Coin Chest!', 1600);
        return;
      }
      mon.hearts = 5;
      mon.nextHeartAt = 0;
      if (typeof window.store === 'function') window.store();
      closeAfter('5 Hearts Refilled! ♥');
    };

    const btnRestore = document.querySelector('#fs-restore-iap');
    if (btnRestore) btnRestore.onclick = () => {
      if (isNative) {
        window.webkit.messageHandlers.fruityStore.postMessage({ action: 'restore' });
      } else if (typeof window.toast === 'function') {
        window.toast('StoreKit 2: Checking Apple Account purchases…', 1500);
      }
    };
  };

  window.openLives = function () {
    window.openVipShopModal('Free players get 5 regenerating Hearts. Go VIP for Unlimited Hearts!');
  };

  window.showInterstitialPreview = function (onDone) {
    if (hasNoAds()) { if (onDone) onDone(); return; }
    if (isNative && window.webkit.messageHandlers.fruityAds) {
      window.webkit.messageHandlers.fruityAds.postMessage({ action: 'showBetweenLevels' });
      if (onDone) onDone();
      return;
    }
    const ov = document.createElement('div');
    ov.className = 'fs-interstitial-overlay';
    ov.innerHTML = `
      <div class="fs-interstitial-card">
        <span class="fs-ad-badge">ADMOB INTERSTITIAL</span>
        <h3>Between-Level Ad Break</h3>
        <p>AdMob Unit: <code>.../3216791783</code><br>Shown ONLY after completing/failing every 2 levels — <b>never while playing a level</b>.</p>
        <div style="display:flex;gap:8px;justify-content:center;">
          <button type="button" class="fs-buy-btn" id="fs-close-int" style="background:#334155;">Continue Game</button>
          <button type="button" class="fs-buy-btn" id="fs-noads-int" style="background:#d97706;">Remove Ads</button>
        </div>
      </div>
    `;
    document.body.appendChild(ov);
    ov.querySelector('#fs-close-int').onclick = () => { ov.remove(); if (onDone) onDone(); };
    ov.querySelector('#fs-noads-int').onclick = () => { ov.remove(); window.openVipShopModal(); };
  };

  const origFinish = window.finish;
  if (typeof origFinish === 'function') {
    window.finish = function () {
      const g = getGame();
      const sv = getSave();
      if (g && g.status === 'lost') {
        spendHeart();
      } else if (g && g.status === 'won' && mon.vip) {
        window.FruitPlayer.wallet(sv).coins += 25;
      }
      origFinish.apply(this, arguments);
      mon.levelsSinceAd++;
      if (!hasNoAds() && mon.levelsSinceAd >= 2) {
        mon.levelsSinceAd = 0;
        saveMon();
        setTimeout(() => window.showInterstitialPreview(), 650);
      } else {
        saveMon();
      }
    };
  }

  window.FruityV2Preview = {
    showHome: () => { if (typeof window.showHome === 'function') window.showHome(); syncUi(); },
    playStage: () => {
      const sv = getSave();
      if (!sv.profile) window.FruitPlayer.setProfile(sv, 'Fruit Explorer', 1);
      const m = document.querySelector('#modal');
      if (m && m.open) m.close();
      if (typeof window.launch === 'function') window.launch(1);
      syncUi();
    },
    openShop: () => window.openVipShopModal(),
    openOutOfMoves: () => {
      const sv = getSave();
      if (!sv.profile) window.FruitPlayer.setProfile(sv, 'Fruit Explorer', 1);
      if (typeof window.showDialog === 'function') {
        window.showDialog(`
          <div class="result-screen result-loss">
            <header class="result-hero"><div class="result-level-tag">OUT OF MOVES</div><h2>So close!</h2></header>
            <div class="result-body">
              <p class="result-performance">Need a few more swaps to finish this harvest?</p>
              <button class="primary-button journey-next" id="v2-buy-moves"><strong>+5 Moves · 60 Coins</strong></button>
              <div style="margin-top:10px;">
                <button class="secondary-button" id="v2-vip-moves" style="width:100%;">★ VIP Unlimited Hearts &amp; Boosters</button>
              </div>
            </div>
          </div>
        `);
        const b1 = document.querySelector('#v2-buy-moves');
        if (b1) b1.onclick = () => {
          if (window.FruitPlayer.spend(sv, 60)) {
            const g = getGame();
            if (g) g.moves += 5;
            document.querySelector('#modal').close();
            if (typeof window.update === 'function') window.update();
            if (typeof window.toast === 'function') window.toast('+5 Moves Added! Keep playing!', 1500);
          } else {
            window.openVipShopModal('Not enough coins! Grab the Starter Pack or Coin Chest.');
          }
        };
        const b2 = document.querySelector('#v2-vip-moves');
        if (b2) b2.onclick = () => window.openVipShopModal();
      }
    },
    showInterstitial: () => window.showInterstitialPreview()
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', injectButtons);
  } else {
    injectButtons();
  }
})();
