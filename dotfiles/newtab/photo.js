// Background picture shared by index.html and focus.html, kept in localStorage as a data URL.
// Load it in <head>, so the picture is there on first paint; the page styles :root[data-photo].
const photo = localStorage.getItem('newtab-photo');
if (photo) {
  document.documentElement.dataset.photo = '';
  document.documentElement.style.backgroundImage = `url("${photo}")`;
}

// One button: picks a picture, or removes the current one
function setupPhoto(button) {
  button.title = photo ? 'Remove background' : 'Set background';
  button.addEventListener('click', () => {
    if (photo) {
      localStorage.removeItem('newtab-photo');
      return location.reload();
    }
    const input = Object.assign(document.createElement('input'), { type: 'file', accept: 'image/*' });
    input.addEventListener('change', async () => {
      try {
        // shrink to the screen: localStorage holds 5 MB
        const image = await createImageBitmap(input.files[0]);
        const scale = Math.min(1, Math.max(screen.width / image.width, screen.height / image.height) * devicePixelRatio);
        const canvas = Object.assign(document.createElement('canvas'), { width: image.width * scale, height: image.height * scale });
        canvas.getContext('2d').drawImage(image, 0, 0, canvas.width, canvas.height);
        localStorage.setItem('newtab-photo', canvas.toDataURL('image/webp', 0.85));
        location.reload();
      } catch (error) {
        alert(`Could not use this picture: ${error.message}`);
      }
    });
    input.click();
  });
}
