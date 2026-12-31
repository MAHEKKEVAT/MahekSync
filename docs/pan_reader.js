// A job owns its workers and decoded pages. Only local byte arrays are accepted.
window.panReader = (() => {
  const jobs = new Map();
  const root = new URL('tessdata/', document.baseURI).href;
  const unclear = 'unclear';

  function check(job) {
    if (job.aborted) throw Error('cancelled');
  }

  function cancel(id) {
    const job = jobs.get(id);
    if (!job) return;
    jobs.delete(id);
    job.aborted = true;
    job.worker?.terminate();
    job.task?.destroy().catch(() => {});
    job.reject(Error('cancelled'));
  }

  function checkQuality(context, width, height) {
    if (Math.min(width, height) < 190 || Math.max(width, height) < 480)
      throw Error(unclear);
    const scale = Math.min(1, 1050 / Math.max(width, height));
    const small = document.createElement('canvas');
    small.width = Math.floor(width * scale);
    small.height = Math.floor(height * scale);
    const ctx = small.getContext('2d', {willReadFrequently: true});
    ctx.drawImage(context.canvas, 0, 0, small.width, small.height);
    const w = small.width, h = small.height;
    const rgba = ctx.getImageData(0, 0, w, h).data;
    small.width = small.height = 0;
    const pixels = new Uint8Array(w * h);
    let sum = 0, edges = 0, detail = 0, border = 0;
    for (let i = 0; i < pixels.length; ++i) {
      const offset = i * 4;
      pixels[i] = (rgba[offset] * 77 + rgba[offset + 1] * 150 + rgba[offset + 2] * 29) >> 8;
      sum += pixels[i];
    }
    for (let y = 1; y < h - 1; ++y) {
      for (let x = 1; x < w - 1; ++x) {
        const i = y * w + x;
        const lap = Math.abs(4 * pixels[i] - pixels[i-w] - pixels[i+w] - pixels[i-1] - pixels[i+1]);
        detail += lap * lap;
        if (lap > 45) {
          edges++;
          if (x <= 2 || y <= 2 || x >= w-3 || y >= h-3) border++;
        }
      }
    }
    const mean = sum / pixels.length;
    if (mean < 30 || mean > 254.85 || edges < 90 ||
        detail / pixels.length < 14 || border > Math.max(45, edges * 0.07))
      throw Error(unclear);
  }

  async function recognize(job, canvas, languages) {
    check(job);
    if (!job.worker) {
      const worker = await Tesseract.createWorker(languages, 1, {
        workerPath: root + 'worker.min.js', workerBlobURL: false,
        corePath: root.slice(0,-1), langPath: root.slice(0,-1),
        cacheMethod: 'none', gzip: true, logger: () => {},
        errorHandler: () => job.reject(Error('ocr'))
      });
      if (job.aborted) { worker.terminate(); throw Error('cancelled'); }
      job.worker = worker;
      await worker.setParameters({tessedit_pageseg_mode: '6', preserve_interword_spaces:'1'});
    }
    const {data} = await job.worker.recognize(canvas);
    check(job);
    if (!Number.isFinite(data.confidence) || data.confidence < 50) throw Error(unclear);
    const lines = [];
    let skipped = false;
    for (const line of data.lines || []) {
      if (!line.text.trim()) continue;
      const reliable = line.confidence >= 65 && line.words.every(word =>
        !/[\p{L}\d]/u.test(word.text) || word.confidence >= 55);
      if (reliable) lines.push(line.text.trim());
      else { lines.push('�'); skipped = true; }
    }
    const text = lines.join('\n');
    if ((text.match(/[\p{L}\d]/gu)||[]).length < 5) throw Error(unclear);
    return {text, skipped};
  }

  function embedded(items) {
    const lines = [];
    let line = '', y = null, right = null;
    function flush() {
      if (line.trim()) lines.push(line.trim());
      line = ''; right = null;
    }
    for (const item of items) {
      if (!item.str) continue;
      const top = item.transform[5];
      if (y !== null && Math.abs(y-top) > Math.max(3,item.height * 0.6)) flush();
      if (right !== null && item.transform[4]-right > 2 && !line.endsWith(' ')) line+=' ';
      line+=item.str;
      y=top;
      right=item.transform[4]+item.width;
      if(item.hasEOL)flush();
    }
    flush();
    return lines.join('\n');
  }

  // Render a small first-page preview without retaining the PDF in the image cache.
  async function preview(data) {
    const task = pdfjsLib.getDocument({data: data.slice(), isEvalSupported: false,
      maxImageSize: 24000000, enableXfa: false, verbosity: 0});
    const canvas = document.createElement('canvas');
    try {
      const doc = await task.promise;
      if (doc.numPages > 12) return null;
      const page = await doc.getPage(1);
      const size = page.getViewport({scale: 1});
      const viewport = page.getViewport({scale: 144 / Math.max(size.width, size.height)});
      canvas.width = Math.ceil(viewport.width);
      canvas.height = Math.ceil(viewport.height);
      await page.render({canvasContext: canvas.getContext('2d'), viewport}).promise;
      const blob = await new Promise(resolve => canvas.toBlob(resolve));
      return new Uint8Array(await blob.arrayBuffer());
    } catch {
      return null;
    } finally {
      canvas.width = canvas.height = 0;
      await task.destroy();
    }
  }

  async function process(job, data, pdf, languages, stage) {
    let bitmap, doc;
    try {
      if (pdf) {
        job.task=pdfjsLib.getDocument({data:data.slice(),isEvalSupported:false,
          stopAtErrors:true, enableXfa:false, maxImageSize:24000000,
          verbosity:0, useSystemFonts:true});
        doc=await job.task.promise;
      } else {
        bitmap=await createImageBitmap(new Blob([data]), {imageOrientation:'from-image'});
      }
      check(job);
      const count=doc ? doc.numPages : 1;
      if (count<1 || count>12) throw Error('pages');
      const results=[];
      for (let n=1; n<=count; n++) {
        check(job);
        stage(1,n,count);
        const canvas=document.createElement('canvas');
        let page;
        try {
          const ctx=canvas.getContext('2d',{alpha:false});
          if (!ctx) throw Error('canvas');
          if (doc) {
            page=await doc.getPage(n);
            const size=page.getViewport({scale:1});
            if (!(size.width>0 && size.height>0)) throw Error('pdf');
            const scale=Math.min(2.6, 2400/Math.max(size.width,size.height));
            const viewport=page.getViewport({scale});
            canvas.width=Math.ceil(viewport.width);
            canvas.height=Math.ceil(viewport.height);
            await page.render({canvasContext:ctx,viewport}).promise;
          } else {
            const scale=Math.min(1,2400/Math.max(bitmap.width,bitmap.height));
            canvas.width=Math.round(bitmap.width*scale);
            canvas.height=Math.round(bitmap.height*scale);
            ctx.fillStyle='white';
            ctx.fillRect(0,0,canvas.width,canvas.height);
            ctx.drawImage(bitmap,0,0,canvas.width,canvas.height);
          }
          check(job);
          checkQuality(ctx,canvas.width,canvas.height);
          stage(2,n,count);
          const embeddedText=page ? embedded((await page.getTextContent()).items) : '';
          check(job);
          const readable=(embeddedText.match(/[\p{L}\d]/gu)||[]).length>=6 && !embeddedText.includes('�');
          const result=readable ? {text:embeddedText,skipped:false} : await recognize(job,canvas,languages);
          if (result.text.length > 100000) throw Error('size');
          // Strip the first eight digits before crossing the interop boundary.
          result.text = result.text.replace(/(?<![0-9०-९૦-૯])[0-9०-९૦-૯]{4}[ -]?[0-9०-९૦-૯]{4}[ -]?([0-9०-९૦-૯]{4})(?![0-9०-९૦-૯])/gu,
            (_,last) => 'XXXX XXXX ' + last);
          results.push(result);
        } finally {
          canvas.width=canvas.height=0;
          page?.cleanup();
        }
      }
      return JSON.stringify(results);
    } finally {
      bitmap?.close();
      if (job.task && !job.aborted) await job.task.destroy();
      job.task=null;
    }
  }

  async function read(id, data, pdf, languages, stage) {
    const job={};
    jobs.set(id,job);
    try {
      const abort=new Promise((_,reject)=>{job.reject=reject;});
      return await Promise.race([process(job,data,pdf,languages,stage),abort]);
    } catch(e) {
      if (e?.message===unclear) return 'unclear';
      if (e?.name==='PasswordException') return 'password';
      if (job.aborted) return 'cancelled';
      return e?.message==='pages'?'pages':'failed';
    } finally {
      cancel(id);
    }
  }

  function drop(handler) {
    const stop = e=>{e.preventDefault();e.stopPropagation();};
    async function receive(event) {
      stop(event);
      const files=Array.from(event.dataTransfer.files);
      if (!files.length) return;
      if (files.length>6 || files.reduce((sum,f)=>sum+f.size,0)>32*1024*1024) {
        handler('',new Uint8Array(),true);
        return;
      }
      for(const [i,file] of files.entries()){
        try {
          const data=new Uint8Array(await file.arrayBuffer());
          handler(file.name,data,i===files.length-1);
        } catch {handler('',new Uint8Array(),true);return;}
      }
    }
    document.addEventListener('drop',receive,true);
    document.addEventListener('dragover',stop,true);
    return ()=> {
      document.removeEventListener('drop',receive,true);
      document.removeEventListener('dragover',stop,true);
    };
  }
  return {read,cancel,drop,preview};
})();
