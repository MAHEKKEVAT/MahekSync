// Browser codecs work on local bytes. Never pass a file URL to PDF.js.
window.panTools = (() => {
  function canvasFor(width, height) {
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    const context = canvas.getContext('2d', {alpha: false});
    if (!context) throw Error('Canvas unavailable');
    context.fillStyle = 'white';
    context.fillRect(0, 0, width, height);
    return {canvas, context};
  }

  async function jpeg(canvas, quality) {
    const blob = await new Promise(resolve =>
      canvas.toBlob(resolve, 'image/jpeg', quality / 100));
    if (!blob || blob.type !== 'image/jpeg') throw Error('JPEG unavailable');
    return new Uint8Array(await blob.arrayBuffer());
  }

  async function image(data, width, height, limit, cover, x, y, zoom) {
    const bitmap = await createImageBitmap(new Blob([data]), {imageOrientation: 'from-image'});
    const {canvas, context} = canvasFor(width, height);
    try {
      const scale = cover ? Math.max(width / bitmap.width, height / bitmap.height) * zoom
                          : Math.min(width / bitmap.width, height / bitmap.height);
      const w = bitmap.width * scale;
      const h = bitmap.height * scale;
      context.imageSmoothingQuality = 'high';
      context.drawImage(bitmap, (width - w) * (cover ? x : 0.5), (height - h) * (cover ? y : 0.5), w, h);
      for (let quality = 96; quality >= 36; quality -= 5) {
        const bytes = await jpeg(canvas, quality);
        if (bytes.length <= limit) return bytes;
      }
      throw Error('Image too large');
    } finally {
      bitmap.close();
      canvas.width = canvas.height = 0;
    }
  }

  async function load(data) {
    const task = pdfjsLib.getDocument({
      data: data.slice(), isEvalSupported: false, stopAtErrors: true,
      enableXfa: false, useSystemFonts: true, maxImageSize: -1
    });
    try {
      const doc = await task.promise;
      return {
        numPages: doc.numPages,
        destroy: () => task.destroy(),
        async render(index, verify) {
          const page = await doc.getPage(index);
          const {width, height} = page.getViewport({scale: 1});
          const scale = verify ? 0.5 : Math.min(2.25, Math.sqrt(6000000 / (width * height)));
          if (!(scale >= 0.5 && width > 0 && height > 0) ||
              Math.max(width,height) * scale > 8192) throw Error('Invalid page size');
          const viewport = page.getViewport({scale});
          const {canvas, context} = canvasFor(Math.ceil(viewport.width), Math.ceil(viewport.height));
          try {
            await page.render({canvasContext: context, viewport}).promise;
            return {
              width, height,
              jpeg: quality => jpeg(canvas, quality),
              release() {
                canvas.width = canvas.height = 0;
                page.cleanup();
              }
            };
          } catch (e) {
            canvas.width = canvas.height = 0;
            page.cleanup();
            throw e;
          }
        }
      };
    } catch (e) {
      await task.destroy();
      throw e;
    }
  }
  return {image, load};
})();
