(() => {
  'use strict';

  const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ---------- 3D starfield background ---------- */
  const canvas = document.getElementById('bg');
  const ctx = canvas.getContext('2d');
  let W = 0, H = 0, stars = [];
  const FOCAL = 420;

  function resize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    W = canvas.width = Math.floor(innerWidth * dpr);
    H = canvas.height = Math.floor(innerHeight * dpr);
    canvas.style.width = innerWidth + 'px';
    canvas.style.height = innerHeight + 'px';
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    buildStars();
  }

  function buildStars() {
    const count = Math.round(Math.min(170, Math.max(70, innerWidth / 9)));
    stars = Array.from({ length: count }, () => spawn(true));
  }

  function spawn(initial) {
    return {
      x: (Math.random() - 0.5) * 2200,
      y: (Math.random() - 0.5) * 1500,
      z: initial ? Math.random() * 1600 + 60 : 1650,
      r: Math.random() * 1.6 + 0.4,
      hue: Math.random() < 0.35 ? '167,139,250' : '255,255,255'
    };
  }

  function drawStars(t) {
    ctx.clearRect(0, 0, innerWidth, innerHeight);
    const cx = innerWidth / 2, cy = innerHeight * 0.42;
    const swayX = Math.sin(t * 0.00018) * 40;
    const swayY = Math.cos(t * 0.00013) * 24;

    for (let i = 0; i < stars.length; i++) {
      const s = stars[i];
      if (!reduce) {
        s.z -= 0.65;
        if (s.z <= 60) stars[i] = spawn(false);
      }
      const z = stars[i].z;
      const k = FOCAL / z;
      const x = cx + (stars[i].x + swayX * (2000 - z) / 1000) * k;
      const y = cy + (stars[i].y + swayY * (2000 - z) / 1000) * k;
      if (x < -20 || x > innerWidth + 20 || y < -20 || y > innerHeight + 20) continue;
      const size = Math.max(0.35, stars[i].r * k * 1.5);
      const alpha = Math.min(0.85, (1 - z / 1700) * 0.85);
      ctx.beginPath();
      ctx.fillStyle = `rgba(${stars[i].hue},${alpha})`;
      ctx.arc(x, y, size, 0, Math.PI * 2);
      ctx.fill();
    }
    requestAnimationFrame(drawStars);
  }

  resize();
  addEventListener('resize', resize, { passive: true });
  requestAnimationFrame(drawStars);

  /* ---------- Phone 3D tilt + ambient rotation ---------- */
  const wrap = document.getElementById('phone-wrap');
  let targetRX = 0, targetRY = 0, curRX = 0, curRY = 0;

  if (!reduce && wrap) {
    addEventListener('pointermove', (e) => {
      const nx = (e.clientX / innerWidth - 0.5) * 2;
      const ny = (e.clientY / innerHeight - 0.5) * 2;
      targetRY = nx * 16;
      targetRX = -ny * 12;
    }, { passive: true });
    addEventListener('pointerleave', () => { targetRX = 0; targetRY = 0; });

    let start = null;
    function tick(t) {
      if (start === null) start = t;
      const idle = (t - start) / 1000;
      const tRX = targetRX + Math.sin(idle * 0.55) * 2.2;
      const tRY = targetRY + Math.cos(idle * 0.45) * 4.5;
      curRX += (tRX - curRX) * 0.08;
      curRY += (tRY - curRY) * 0.08;
      wrap.style.transform = `rotateX(${curRX.toFixed(2)}deg) rotateY(${curRY.toFixed(2)}deg)`;
      requestAnimationFrame(tick);
    }
    requestAnimationFrame(tick);
  }

  /* ---------- Screenshot cycle in the phone ---------- */
  const shots = Array.from(document.querySelectorAll('#screen .shot'));
  let active = 0;
  if (shots.length > 1 && !reduce) {
    setInterval(() => {
      shots[active].classList.remove('is-active');
      active = (active + 1) % shots.length;
      shots[active].classList.add('is-active');
    }, 3200);
  }

  /* ---------- Reveal on scroll ---------- */
  document.querySelectorAll('.hero .reveal').forEach((el) => el.classList.add('in'));
  const revealEls = document.querySelectorAll('.reveal');
  if ('IntersectionObserver' in window && !reduce) {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((en) => {
        if (en.isIntersecting) {
          en.target.classList.add('in');
          io.unobserve(en.target);
        }
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -40px 0px' });
    revealEls.forEach((el, i) => {
      el.style.transitionDelay = `${Math.min(i % 8, 7) * 45}ms`;
      io.observe(el);
    });
  } else {
    revealEls.forEach((el) => el.classList.add('in'));
  }

  /* ---------- Gallery lightbox ---------- */
  const lb = document.getElementById('lightbox');
  const lbImg = document.getElementById('lb-img');
  document.querySelectorAll('.gallery figure').forEach((fig) => {
    fig.addEventListener('click', () => {
      const img = fig.querySelector('img');
      lbImg.src = img.src;
      lbImg.alt = img.alt;
      lb.hidden = false;
    });
  });
  function closeLb() { lb.hidden = true; lbImg.src = ''; }
  lb.addEventListener('click', (e) => { if (e.target === lb || e.target.id === 'lb-close') closeLb(); });
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !lb.hidden) closeLb(); });

  /* ---------- Latest release info (GitHub API, no auth) ---------- */
  const dlMeta = document.getElementById('dl-meta');
  const factVersion = document.getElementById('fact-version');
  const factSize = document.getElementById('fact-size');
  const dlBtn = document.getElementById('download');
  const API = 'https://api.github.com/repos/BerkeHazar/HStream/releases/latest';

  fetch(API, { headers: { Accept: 'application/vnd.github+json' } })
    .then((r) => (r.ok ? r.json() : Promise.reject(r.status)))
    .then((rel) => {
      const tag = String(rel.tag_name || '').replace(/^v/i, '');
      const apk = (rel.assets || []).find((a) => /\.apk$/i.test(a.name));
      if (tag) {
        factVersion.textContent = tag;
        if (dlMeta) dlMeta.textContent = `Sürüm ${tag} · GitHub Releases`;
      }
      if (apk) {
        const mb = (apk.size / 1048576).toFixed(1).replace('.', ',');
        factSize.textContent = `~${mb} MB`;
        dlBtn.href = apk.browser_download_url;
      }
    })
    .catch(() => { /* API rate limit or offline: static text stays */ });
})();
