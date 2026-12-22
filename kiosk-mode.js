// Only the local touchscreen kiosk hides the cursor. Tablet/PC access retains it.
if (new URLSearchParams(window.location.search).get('touch') === '1') {
  document.documentElement.classList.add('cocktailbot-touch');
}
