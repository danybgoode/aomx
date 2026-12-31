(function(){
  // Builds before the rename kept their offline copy under the old name; the new worker doesn't clear it.
  if(window.caches)caches.keys().then(function(keys){keys.forEach(function(key){if(key.indexOf('La Roma Pocket-sw-cache-')===0)caches.delete(key);});}).catch(function(){});
  function mount(){
    if(document.querySelector('.bflr-pocket-tools'))return;
    var spanish=/^es/i.test(navigator.language||'');
    var tools=document.createElement('nav');
    tools.className='bflr-pocket-tools';
    tools.setAttribute('aria-label',spanish?'Controles de Battle for La Roma Pocket':'Battle for La Roma Pocket controls');

    var home=document.createElement('a');
    home.href='/';
    home.textContent='⌂';
    home.title=spanish?'Volver a Battle for La Roma':'Back to Battle for La Roma';
    home.setAttribute('aria-label',home.title);
    tools.appendChild(home);

    var fullscreen=document.createElement('button');
    fullscreen.type='button';
    fullscreen.textContent='⛶';
    fullscreen.title=spanish?'Pantalla completa':'Full screen';
    fullscreen.setAttribute('aria-label',fullscreen.title);
    var standalone=(window.matchMedia&&window.matchMedia('(display-mode: standalone)').matches)||window.navigator.standalone===true;
    if(standalone||!document.documentElement.requestFullscreen)fullscreen.hidden=true;
    fullscreen.addEventListener('click',async function(){
      try{
        if(document.fullscreenElement){await document.exitFullscreen();return;}
        await document.documentElement.requestFullscreen();
      }catch(e){fullscreen.setAttribute('aria-label',spanish?'Pantalla completa no disponible':'Full screen unavailable');}
    });
    tools.appendChild(fullscreen);
    document.body.appendChild(tools);
  }
  if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',mount,{once:true});
  else mount();
})();
