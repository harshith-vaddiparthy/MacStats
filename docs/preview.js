const readings = [
  {
    key: 'cpu', label: 'CPU', title: '34% CPU usage',
    alt: '34% CPU usage, 2.72 GHz, per-core history, 8% system and 26% user load',
    explanation: 'The peaks show when your processor was busiest. In this sample, apps use 26% and the system uses 8%.'
  },
  {
    key: 'memory', label: 'Memory', title: '10 GB of 16 GB in use',
    alt: '10 GB of memory used, 6 GB free, normal pressure and no swap in use',
    explanation: 'A full memory gauge alone doesn’t mean your Mac is struggling. Pressure is normal here, with no swap in use.'
  },
  {
    key: 'disk', label: 'Disk', title: '382 GB free',
    alt: '382 GB free and 618 GB used. Disk activity shows writes above the line and reads below it.',
    explanation: 'Check how much space is left before an export. The chart separates writes above the line from reads below it.'
  },
  {
    key: 'network', label: 'Network', title: '13 MB/s down, 2 MB/s up',
    alt: '13 MB/s download, 2 MB/s upload, connection history and total data transferred',
    explanation: 'The two rates show what’s coming in and going out. The green squares are successful connectivity checks in this sample.'
  }
];

const demo = document.querySelector('.instrument');
const menu = demo.querySelector('.menu-bar');
const buttons = [...menu.querySelectorAll('[data-key]')];
const appearance = document.querySelector('#appearance');
const panelLink = document.querySelector('#panel-link');
const panel = panelLink.querySelector('img');
const sampleLabel = document.querySelector('#sample-label');
const tour = document.querySelector('#tour');
const start = document.querySelector('#try-demo');
const next = document.querySelector('#next-reading');
const zoom = document.querySelector('#zoom');
const setupLink = document.querySelector('#setup-link');
const setupImage = setupLink.querySelector('img');
const setupNext = document.querySelector('#setup-next');
const supported = typeof tour.showModal === 'function';
const system = matchMedia('(prefers-color-scheme: dark)');
let current = 0;
let manualAppearance;
let secondStep = false;
let request = 0;

// Only commit a selection once its picture has loaded. A slow response must
// never replace a more recent selection or pair the wrong text with a panel.
async function select(index, mode = demo.dataset.appearance) {
  const ticket = ++request;
  const reading = readings[index];
  const path = `screens/${reading.key}-${mode}.webp`;
  const image = new Image();
  image.src = path;
  demo.setAttribute('aria-busy', 'true');
  try {
    await image.decode();
  } catch {
    if (ticket === request) sampleLabel.textContent = `Couldn’t load ${reading.label}. Try again.`;
    return;
  } finally {
    if (ticket === request) demo.removeAttribute('aria-busy');
  }
  if (ticket !== request) return;
  current = index;
  demo.dataset.appearance = mode;
  buttons.forEach((button, i) => button.setAttribute('aria-pressed', String(i === index)));
  panelLink.href = path;
  panelLink.setAttribute('aria-label', `View full ${reading.label} panel`);
  panel.alt = reading.alt;
  panel.width = image.naturalWidth;
  panel.height = image.naturalHeight;
  panel.classList.remove('swap');
  panel.src = path;
  requestAnimationFrame(() => panel.classList.add('swap'));
  sampleLabel.textContent = `${reading.label} preview`;
  const switchTo = mode === 'dark' ? 'light' : 'dark';
  appearance.querySelector('img').src = `icons/${mode === 'dark' ? 'sun' : 'moon'}.svg`;
  appearance.title = `Show ${switchTo} panels`;
  appearance.setAttribute('aria-label', appearance.title);
  tour.querySelector('h3').textContent = reading.title;
  tour.querySelector('.reading p').textContent = reading.explanation;
  next.querySelector('span').textContent = `Next: ${readings[(index + 1) % readings.length].label}`;
}

buttons.forEach((button, i) => {
  button.addEventListener('click', () => select(i));
  button.addEventListener('keydown', event => {
    const targets = { ArrowLeft: (i + buttons.length - 1) % buttons.length, ArrowRight: (i + 1) % buttons.length, Home: 0, End: buttons.length - 1 };
    if (!Object.hasOwn(targets, event.key)) return;
    event.preventDefault();
    const target = buttons[targets[event.key]];
    target.focus({ preventScroll: true });
    target.click();
  });
});
appearance.addEventListener('click', () => {
  manualAppearance = demo.dataset.appearance === 'dark' ? 'light' : 'dark';
  select(current, manualAppearance);
  updateSetup();
});
menu.hidden = false;
select(0);

if (supported) {
  start.hidden = false;
  start.addEventListener('click', () => {
    document.querySelector('#tour-slot').append(demo);
    tour.showModal();
    tour.scrollTop = 0;
    buttons[current].focus({ preventScroll: true });
  });
  tour.addEventListener('close', () => {
    document.querySelector('#demo').append(demo);
    start.focus({ preventScroll: true });
  });
  next.addEventListener('click', () => {
    select((current + 1) % readings.length);
    if (matchMedia('(max-width: 759px)').matches) tour.scrollTop = 0;
  });
  for (const dialog of [tour, zoom]) {
    dialog.querySelector('.close').addEventListener('click', () => dialog.close());
    dialog.addEventListener('click', event => {
      if (event.target === dialog) dialog.close();
    });
  }
  for (const link of document.querySelectorAll('#panel-link, .shot')) {
    link.addEventListener('click', event => {
      if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      const image = document.querySelector('#zoom-image');
      image.src = link.href;
      image.alt = link.querySelector('img').alt;
      zoom.showModal();
    });
  }
}

function updateSetup() {
  const name = secondStep ? 'options' : 'welcome';
  const theme = manualAppearance || (system.matches ? 'dark' : 'light');
  const path = `screens/${name}-${theme}.webp`;
  setupImage.src = path;
  setupImage.alt = secondStep ? 'MacStats showing the chosen widgets and an optional, unchecked start-at-login box' : 'MacStats setup with four widget presets: Default, Basic, Recommended and Extended';
  setupLink.href = path;
  setupLink.setAttribute('aria-label', secondStep ? 'Enlarge login options' : 'Enlarge MacStats layout picker');
  setupNext.querySelector('span').textContent = secondStep ? 'Show widget layouts' : 'Preview the next step';
}
setupNext.hidden = false;
setupNext.addEventListener('click', () => {
  secondStep = !secondStep;
  setupLink.classList.remove('swap');
  updateSetup();
  requestAnimationFrame(() => setupLink.classList.add('swap'));
});
system.addEventListener('change', updateSetup);
updateSetup();

function restoreBuildLink() {
  if (location.hash === '#build') document.querySelector('#build').open = true;
}
window.addEventListener('hashchange', restoreBuildLink);
restoreBuildLink();
