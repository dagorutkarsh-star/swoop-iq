/* Native export compatibility for the recovered Android web application. */
(() => {
  const send = (action, text = '') => window.webkit.messageHandlers.swoop.postMessage({action, text});
  window.AndroidExport = {
    saveSession: text => send('session', text),
    saveReport: text => send('report', text),
    printReport: () => send('print')
  };
  document.getElementById('export').onclick = () => AndroidExport.saveSession(JSON.stringify(flights, null, 2));
  window.print = () => send('print');
  window.swoopImport = entries => {
    const files = entries.map(({name, data}) => new File([
      Uint8Array.from(atob(data), c => c.charCodeAt(0))
    ], name, {type: name.endsWith('.json') ? 'application/json' : 'application/octet-stream'}));
    // importFiles catches file errors and updates the existing error UI.
    importFiles(files).catch(error => { document.getElementById('status').textContent = error.message; });
    return true;
  };
})();
