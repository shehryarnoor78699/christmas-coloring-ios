(function () {
  'use strict';

  let isPro = false;
  let prices = {};

  function postStore(msg) {
    try { window.webkit?.messageHandlers?.nursingStore?.postMessage(msg); } catch {}
  }

  window.NursingV2Bridge = {
    sync: function (data) {
      if (!data) return;
      isPro = !!data.isPro;
      if (data.prices) prices = data.prices;
    },
    notify: function (msg) {
      if (window.LactationApp && typeof window.LactationApp.showToast === 'function') window.LactationApp.showToast(msg);
      else alert(msg);
    }
  };

  const DIET_7_DAYS = [
    { day: 'Day 1 (Free)', free: true, kcal: '2,310 kcal', meals: [['Breakfast', 'Steel-Cut Oats, Chia, Almonds & Berries', '520 kcal'], ['Snack', 'Fenugreek & Date Lactation Smoothie', '280 kcal'], ['Lunch', 'Wild Salmon, Quinoa & Spinach Bowl', '640 kcal'], ['Snack', 'Greek Yogurt, Walnuts & Flaxseed', '290 kcal'], ['Dinner', 'Herb Chicken / Lentils & Sweet Potato', '580 kcal']] },
    { day: 'Day 2 · Iron & Choline Boost', free: false, kcal: '2,340 kcal', meals: [['Breakfast', '2 Pasture Eggs, Avocado & Whole Grain Toast', '510 kcal'], ['Lunch', 'Turkey, Chickpea & Kale Harvest Salad', '620 kcal'], ['Dinner', 'Baked Cod, Brown Rice & Roasted Broccoli', '640 kcal']] },
    { day: 'Day 3 · Galactagogue Oats & Flax', free: false, kcal: '2,290 kcal', meals: [['Breakfast', 'Warm Oatmeal Lactation Bake + Walnuts', '540 kcal'], ['Lunch', 'Red Lentil Dal, Spinach & Basmati Rice', '610 kcal'], ['Dinner', 'Grilled Salmon, Asparagus & Quinoa', '620 kcal']] },
    { day: 'Day 4 · Calcium & Hydration', free: false, kcal: '2,320 kcal', meals: [['Breakfast', 'Greek Yogurt Parfait + Hemp Hearts', '480 kcal'], ['Lunch', 'Chicken & Sweet Potato Power Bowl', '650 kcal'], ['Dinner', 'Tofu / Shrimp Stir-Fry with Sesame & Greens', '590 kcal']] },
    { day: 'Day 5 · Omega-3 & Energy', free: false, kcal: '2,350 kcal', meals: [['Breakfast', 'Banana Almond Lactation Pancakes', '530 kcal'], ['Lunch', 'Mediterranean Tuna & White Bean Salad', '600 kcal'], ['Dinner', 'Grass-Fed Beef Stew with Root Veggies', '660 kcal']] },
    { day: 'Day 6 · Postpartum Recovery', free: false, kcal: '2,300 kcal', meals: [['Breakfast', 'Spinach & Feta Omelet + Berries', '490 kcal'], ['Lunch', 'Quinoa, Black Bean & Roasted Squash Bowl', '610 kcal'], ['Dinner', 'Roast Chicken, Sweet Mash & Green Beans', '640 kcal']] },
    { day: 'Day 7 · Family Prep & Smoothies', free: false, kcal: '2,330 kcal', meals: [['Breakfast', 'Overnight Oats with Brewer’s Yeast & Flax', '530 kcal'], ['Lunch', 'Baked Trout, Barley & Cucumber Dill Salad', '620 kcal'], ['Dinner', 'Chickpea Coconut Curry & Steamed Rice', '630 kcal']] }
  ];

  function openNursingProModal() {
    const ov = document.querySelector('#modal-overlay');
    if (!ov) return;
    ov.classList.remove('hidden');
    ov.innerHTML = `
      <div style="background:linear-gradient(135deg,#881337,#be185d);border-radius:22px;padding:20px;max-width:350px;margin:auto;color:#fff;border:2px solid #fef08a;">
        <div style="font-size:10.5px;font-weight:800;color:#fef08a;letter-spacing:0.06em;">ZERO ADS · MATERNAL WELLNESS PRO</div>
        <h3 style="margin:4px 0 8px;font-size:21px;">Nursing Plus Pro</h3>
        <ul style="margin:0 0 14px;padding-left:18px;font-size:12.5px;line-height:1.55;color:#ffe4e6;">
          <li>Full <b>7-Day Lactation Diet Plans &amp; Recipes</b></li>
          <li><b>Galactagogue Grocery List</b> &amp; Nursing Smoothies</li>
          <li><b>Unlimited Daily Calorie &amp; Water History</b></li>
          <li><b>Doctor / Dietitian PDF Summary Export</b></li>
        </ul>
        <button data-pid="nursing_pro_weekly" style="width:100%;border:0;border-radius:12px;padding:11px;background:#fef08a;color:#4c0519;font-weight:800;font-size:13px;cursor:pointer;margin-bottom:7px;">Weekly · ${prices.nursing_pro_weekly || '$2.99'} / wk (3-Day Free Trial)</button>
        <button data-pid="nursing_pro_monthly" style="width:100%;border:0;border-radius:12px;padding:11px;background:#ffffff;color:#4c0519;font-weight:800;font-size:13px;cursor:pointer;margin-bottom:7px;">Monthly · ${prices.nursing_pro_monthly || '$4.99'} / mo</button>
        <button data-pid="nursing_pro_lifetime" style="width:100%;border:0;border-radius:12px;padding:11px;background:#14b8a6;color:#ffffff;font-weight:800;font-size:13px;cursor:pointer;margin-bottom:10px;">Lifetime Access · ${prices.nursing_pro_lifetime || '$9.99'} Once</button>
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <button id="bf-restore" style="border:0;background:transparent;color:#fef08a;text-decoration:underline;font-size:12px;font-weight:700;cursor:pointer;">Restore Purchases</button>
          <button id="bf-close" style="border:0;background:rgba(255,255,255,0.18);color:#fff;border-radius:8px;padding:6px 12px;font-size:12px;font-weight:700;cursor:pointer;">Close</button>
        </div>
      </div>
    `;
    ov.querySelectorAll('[data-pid]').forEach(b => {
      b.onclick = () => postStore({ action: 'buy', productId: b.dataset.pid });
    });
    ov.querySelector('#bf-restore').onclick = () => postStore({ action: 'restore' });
    ov.querySelector('#bf-close').onclick = () => ov.classList.add('hidden');
  }

  function injectDietAndProBanner() {
    postStore({ action: 'sync' });
    const container = document.querySelector('#screen-container');
    if (!container) return;

    const addBanner = () => {
      if (!container.querySelector('.bf-v2-banner')) {
        const b = document.createElement('div');
        b.className = 'bf-v2-banner';
        b.innerHTML = `
          <div>
            <small style="font-weight:800;opacity:0.9;">NURSING WELLNESS STUDIO</small>
            <div style="font-size:14.5px;font-weight:800;">${isPro ? 'Nursing Plus Pro Active ✓' : '7-Day Lactation Diet Plan & Pro'}</div>
          </div>
          <button class="bf-v2-pro-btn" type="button">${isPro ? 'Pro Active ✓' : 'Unlock Pro'}</button>
        `;
        b.querySelector('button').onclick = openNursingProModal;
        container.prepend(b);
      }

      // If user is on Meal Studio tab, render full Day 1 (Free) + Days 2–7 (Pro) Lactation Diet Plan!
      const activeMealTab = document.querySelector('.nav-btn[data-tab="meals"].active');
      if (activeMealTab && !container.querySelector('.bf-diet-7day-wrap')) {
        const wrap = document.createElement('div');
        wrap.className = 'bf-diet-7day-wrap';
        wrap.innerHTML = '<h3 style="margin:12px 0 8px;color:#881337;font-size:16px;">7-Day Lactation Diet Plan</h3>' +
          DIET_7_DAYS.map(d => {
            const locked = !d.free && !isPro;
            return `
              <div class="bf-diet-day" style="${locked ? 'opacity:0.85;' : ''}">
                <h4><span>${d.day}</span><span style="color:#0f766e;">${d.kcal}</span></h4>
                ${locked
                  ? `<p style="margin:0 0 8px;font-size:12px;color:#6b7280;">Galactagogue-rich meal schedule locked in Nursing Plus Pro.</p>
                     <button type="button" class="bf-unlock-diet" style="border:0;border-radius:10px;padding:8px 12px;background:#be185d;color:#fff;font-weight:700;font-size:12px;cursor:pointer;">Unlock Days 2–7</button>`
                  : d.meals.map(m => `<div class="bf-diet-row"><span><b>${m[0]}:</b> ${m[1]}</span><b>${m[2]}</b></div>`).join('')
                }
              </div>
            `;
          }).join('');
        wrap.querySelectorAll('.bf-unlock-diet').forEach(btn => btn.onclick = openNursingProModal);
        container.appendChild(wrap);
      }
    };

    const obs = new MutationObserver(() => setTimeout(addBanner, 30));
    obs.observe(container, { childList: true });
    addBanner();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', injectDietAndProBanner);
  else injectDietAndProBanner();
})();
