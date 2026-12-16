'use strict';
const byId = id => document.getElementById(id);
const theme = byId('theme');
const header = byId('site-header');
const nav = byId('nav');
const navToggle = byId('nav-toggle');
function applyTheme(dark) {
  document.documentElement.dataset.theme = dark ? 'dark' : 'light';
  theme.setAttribute('aria-label', dark ? 'Use light theme' : 'Use dark theme');
  document.querySelector('meta[name=theme-color]').content = dark ? '#0c1825' : '#ffffff';
}
applyTheme(document.documentElement.dataset.theme === 'dark');
theme.addEventListener('click', () => {
  applyTheme(document.documentElement.dataset.theme !== 'dark');
  try { localStorage.setItem('merah-theme', document.documentElement.dataset.theme); } catch {}
});
function setMenu(open) {
  nav.classList.toggle('open', open);
  navToggle.setAttribute('aria-expanded', String(open));
}
navToggle.onclick = () => setMenu(!nav.classList.contains('open'));
document.addEventListener('click', event => {
  if (!header.contains(event.target) || event.target.closest('a')) setMenu(false);
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && nav.classList.contains('open')) {
    setMenu(false);
    navToggle.focus();
  }
});
const anchors = [...nav.querySelectorAll('a')];
function currentSection() {
  const selected = anchors.filter(a => document.querySelector(a.hash).getBoundingClientRect().top <= header.offsetHeight + 70).pop() || anchors[0];
  const current = window.scrollY + innerHeight >= document.documentElement.scrollHeight - 3 ? anchors.at(-1) : selected;
  for (const a of anchors) {
    if (a === current) a.setAttribute('aria-current','location');
    else a.removeAttribute('aria-current');
  }
}
window.addEventListener('scroll',currentSection,{passive:true});
window.addEventListener('resize',currentSection);
currentSection();

const toggle = byId('papers-toggle');
toggle.onclick = () => {
  const all = byId('publications').hidden;
  byId('featured').hidden = all;
  byId('publications').hidden = !all;
  toggle.setAttribute('aria-expanded',String(all));
  toggle.querySelector('span').textContent = all ? 'Highlights' : 'All publications';
  byId('papers-heading').textContent = all ? 'Publications' : 'Selected research';
};
const dialog = byId('paper-dialog');
const body = byId('paper-body');
byId('dismiss').onclick = () => dialog.close();
dialog.addEventListener('click',event => {
  if (event.target === dialog) dialog.close();
});
for (const el of document.querySelectorAll('[data-paper]')) {
  el.addEventListener('click',event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    body.replaceChildren(byId('paper-' + el.dataset.paper).content.cloneNode(true));
    const cite = body.querySelector('.citation');
    const citing = el.tagName === 'BUTTON';
    cite.open = citing;
    dialog.showModal();
    dialog.scrollTop = citing ? dialog.scrollHeight : 0;
    body.querySelector('.copy-cite').onclick = async () => {
      const field = cite.querySelector('code');
      const status = cite.querySelector('.copy-note');
      try {
        await navigator.clipboard.writeText(field.textContent);
        status.textContent = 'Citation copied.';
      } catch {
        const range = document.createRange();
        range.selectNodeContents(field);
        const selection = window.getSelection();
        selection.removeAllRanges();
        selection.addRange(range);
        status.textContent = 'Text selected. Use your device’s Copy command.';
      }
    };
  });
}
const filters = document.querySelectorAll('[data-filter]');
const projects = [...document.querySelectorAll('.project')];
function chooseProjects(group) {
  for (const filter of filters) filter.setAttribute('aria-pressed',String(filter.dataset.filter===group));
  for (const item of projects) {
    item.hidden = item.dataset.group !== group;
    item.classList.remove('last');
  }
  projects.filter(p=>!p.hidden).at(-1).classList.add('last');
}
for (const filter of filters) filter.onclick = () => chooseProjects(filter.dataset.filter);
chooseProjects('internships');
function linkedProject() {
  const project = projects.find(p=>p.id === location.hash.slice(1));
  if(!project) return;
  chooseProjects(project.dataset.group);
  project.open=true;
  project.scrollIntoView();
}
window.addEventListener('hashchange', linkedProject);
linkedProject();

// Uniform linear array of isotropic elements spaced by half a wavelength.
// The normalised Dirichlet kernel is evaluated on the forward half-plane.
const angle = byId('steer');
const count = byId('count');
const radians = degrees => degrees * Math.PI / 180;
function renderArray() {
  const n = Number(count.value);
  const theta = Number(angle.value);
  const a = radians(theta);
  const position = (r,t) => [(234 + r * Math.sin(t)).toFixed(2), (219 - r * Math.cos(t)).toFixed(2)];
  const [x,y] = position(180,a);
  const points = [];
  for(let i = -720; i <= 720; i++) {
    const t = radians(i/8);
    const phase = Math.PI * (Math.sin(t) - Math.sin(a))/2;
    const gain = Math.abs(Math.sin(phase)) < 1e-10 ? 1 : Math.abs(Math.sin(n*phase)/(n*Math.sin(phase)));
    points.push(position(180*gain,t).join(' '));
  }
  byId('pattern').setAttribute('d','M234 219L'+points.join('L')+'Z');
  byId('guide').setAttribute('d','M234 219L'+x+' '+y);
  byId('peak').setAttribute('cx',x);
  byId('peak').setAttribute('cy',y);
  byId('angle').value = theta + '°';
  byId('total').value = n;
  angle.setAttribute('aria-valuetext',theta+' degrees');
  byId('array-plot').setAttribute('aria-label','Normalised response of '+n+' antennas at a steering angle of '+theta+' degrees');
  const elements=byId('elements');
  if (elements.childElementCount===n) return;
  elements.replaceChildren();
  for(let k=0;k<n;k++){
    const dot = document.createElementNS('http://www.w3.org/2000/svg','circle');
    dot.setAttribute('cx', 234+(k-(n-1)/2)*10);
    dot.setAttribute('cy','230');
    dot.setAttribute('r','3.15');
    dot.setAttribute('fill','#8ee5d9');
    elements.appendChild(dot);
  }
}
angle.oninput = count.oninput = renderArray;
renderArray();

