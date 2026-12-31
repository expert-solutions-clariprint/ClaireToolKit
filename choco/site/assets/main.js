function enableCopy(button, elements) {
  const original = button.textContent;
  const text = elements.map(node => node.textContent).join('\n');
  let timer;
  button.setAttribute('aria-live','polite');
  button.onclick = async () => {
    clearTimeout(timer);
    let copied = false;
    try {
      await navigator.clipboard.writeText(text);
      copied = true;
    } catch {
      // File previews and non-secure hosts can lack the Clipboard API.
      const area = document.createElement('textarea');
      area.className = 'copy-buffer';
      area.value = text;
      document.body.append(area);
      area.select();
      try { copied = document.execCommand('copy'); } catch { /* manual selection below */ }
      area.remove();
      button.focus({preventScroll:true});
    }
    if (!copied) {
      if (elements.length === 1) window.getSelection().selectAllChildren(elements[0]);
      else window.prompt('Copiez les commandes',text);
    }
    button.textContent = copied ? 'Copié ✓' : 'Copie manuelle';
    timer = setTimeout(() => {button.textContent = original;},2000);
  };
}
for (const line of document.querySelectorAll('.command')) {
  enableCopy(line.querySelector('button'),[line.querySelector('code')]);
}
for (const all of document.querySelectorAll('.copy-all')) {
  enableCopy(all,[...all.closest('.terminal').querySelectorAll('code')]);
}

// Choco queensProblem(8). One row per column, from a to h.
const solutions = `15863724 16837425 17468253 17582463 24683175 25713864 25741863 26174835
26831475 27368514 27581463 28613574 31758246 35281746 35286471 35714286
35841726 36258174 36271485 36275184 36418572 36428571 36814752 36815724
36824175 37285146 37286415 38471625 41582736 41586372 42586137 42736815
42736851 42751863 42857136 42861357 46152837 46827135 46831752 47185263
47382516 47526138 47531682 48136275 48157263 48531726 51468273 51842736
51863724 52468317 52473861 52617483 52814736 53168247 53172864 53847162
57138642 57142863 57248136 57263148 57263184 57413862 58413627 58417263
61528374 62713584 62714853 63175824 63184275 63185247 63571428 63581427
63724815 63728514 63741825 64158273 64285713 64713528 64718253 68241753
71386425 72418536 72631485 73168524 73825164 74258136 74286135 75316824
82417536 82531746 83162574 84136275`.split(/\s+/);
const board = document.querySelector('#board');
const crown = `<svg viewBox="0 0 40 40" aria-hidden="true" fill="currentColor">
  <circle cx="5" cy="12" r="2.4"/><circle cx="12" cy="8" r="2.4"/><circle cx="20" cy="5" r="2.4"/>
  <circle cx="28" cy="8" r="2.4"/><circle cx="35" cy="12" r="2.4"/>
  <path d="M5 13L13 21L12 9L18 19L20 6L22 19L28 9L27 21L35 13L30 26Q20 23 10 26Z"/>
  <path d="M10 28Q20 25 30 28L31 31Q20 28 9 31ZM8 33Q20 30 32 33L33 36H7Z"/>
</svg>`;
let current = 0;
const squares = Array.from({length:64}, (_,i) => {
  const tile = document.createElement('div');
  const col = i % 8, row = 8 - Math.floor(i / 8);
  tile.className = 'square' + ((col + row) % 2 ? '' : ' light');
  board.append(tile);
  return {tile, col, row};
});
function highlight(queen) {
  for (const cell of squares) {
    const dx = queen ? Math.abs(queen.col - cell.col) : 0;
    const dy = queen ? Math.abs(queen.row - cell.row) : 0;
    cell.tile.classList.toggle('line', !!queen && (!dx || !dy || dx === dy));
    cell.tile.classList.toggle('active', queen === cell);
  }
}
function draw(delta) {
  current = (current + delta + solutions.length) % solutions.length;
  const rows = solutions[current];
  highlight(null);
  for (const cell of squares) {
    const occupied = Number(rows[cell.col]) === cell.row;
    cell.tile.innerHTML = occupied ? crown : '';
    cell.tile.onpointerenter = () => highlight(occupied ? cell : null);
  }
  board.setAttribute('aria-label','Reines en ' + [...rows].map((r,i) => 'abcdefgh'[i]+r).join(', '));
  document.querySelector('#position').textContent = 'Solution ' + String(current+1).padStart(2,'0') + ' / 92';
}
board.onpointerleave = () => highlight(null);
document.querySelector('#prev').onclick = () => draw(-1);
document.querySelector('#next').onclick = () => draw(1);
draw(0);

const choices = document.querySelectorAll('.choices button');
function selectModel(id) {
  for (const tab of choices) {
    const target = tab.getAttribute('aria-controls');
    tab.setAttribute('aria-pressed',String(target === id));
    document.getElementById(target).hidden = target !== id;
  }
}
for (const tab of choices) tab.onclick = () => selectModel(tab.getAttribute('aria-controls'));
selectModel('reines');

function highlightCode(code, source) {
  const tokens = /("[^"]*"|\b(?:let|in|for)\b|\b\d+\b|\b\w+(?=\())/g;
  code.replaceChildren();
  source.split(tokens).forEach((text,i) => {
    if (i%2 === 0) return code.append(text);
    const part = document.createElement('span');
    part.className = text.startsWith('"') ? 'str' : /^\d/.test(text) ? 'num' :
        ['let','in','for'].includes(text) ? 'kw' : 'fn';
    part.textContent = text;
    code.append(part);
  });
}
for (const pre of document.querySelectorAll('article pre')) {
  const code = pre.querySelector('code');
  const source = code.textContent;
  const box = document.createElement('div');
  box.className = 'codebox';
  pre.before(box);
  box.innerHTML = '<div class="tools"><span>exemple.cl</span><a download="exemple.cl">Télécharger ↓</a><button type="button">Copier</button></div>';
  box.append(pre);
  highlightCode(code,source);
  box.querySelector('a').href = URL.createObjectURL(new Blob([source+'\n'], {type:'text/plain;charset=utf-8'}));
  enableCopy(box.querySelector('button'),[code]);
}
