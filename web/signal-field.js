(() => {
  const canvas = document.getElementById('signal-field');
  if (!canvas) return;
  const gl = canvas.getContext('webgl', { alpha: true, antialias: false, depth: false });
  if (!gl) return;
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

  const vs = `attribute vec2 p; varying vec2 v; void main(){v=p*.5+.5;gl_Position=vec4(p,0.,1.);}`;
  const fs = `precision mediump float; varying vec2 v; uniform float t;
    void main(){
      vec2 q=v; q.y*=.6;
      float w=sin((q.x*8.+t*.35))*sin((q.y*5.-t*.28));
      float r=length(q-vec2(.5+.18*sin(t*.2),.45));
      float ring=smoothstep(.28,.0,abs(r-.22-.04*sin(t*.5)));
      vec3 teal=vec3(.34,.85,.77), amber=vec3(.94,.71,.36);
      vec3 c=mix(teal,amber,clamp(w*.5+.5,0.,1.));
      gl_FragColor=vec4(c,(ring*.16+w*.05)*.55);
    }`;
  const sh = (type, src) => {
    const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s);
    return gl.getShaderParameter(s, gl.COMPILE_STATUS) ? s : null;
  };
  const v = sh(gl.VERTEX_SHADER, vs), f = sh(gl.FRAGMENT_SHADER, fs);
  if (!v || !f) return;
  const p = gl.createProgram(); gl.attachShader(p, v); gl.attachShader(p, f); gl.linkProgram(p);
  if (!gl.getProgramParameter(p, gl.LINK_STATUS)) return;
  gl.useProgram(p);

  const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1,-1, 3,-1, -1,3]), gl.STATIC_DRAW);
  const loc = gl.getAttribLocation(p, 'p'); gl.enableVertexAttribArray(loc);
  gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
  const uni = gl.getUniformLocation(p, 't');

  const resize = () => {
    const d = Math.min(devicePixelRatio || 1, 1.5);
    const w = Math.floor(canvas.clientWidth * d), h = Math.floor(canvas.clientHeight * d);
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w; canvas.height = h; gl.viewport(0, 0, w, h);
    }
  };
  let raf = 0;
  const draw = ts => {
    resize(); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
    gl.uniform1f(uni, reduce ? 0 : ts / 1000);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    if (!reduce && raf) raf = requestAnimationFrame(draw);
  };
  const start = () => {
    if (reduce || raf) { draw(0); return; }
    raf = requestAnimationFrame(draw);
  };
  const stop = () => { if (raf) cancelAnimationFrame(raf); raf = 0; };

  window.addEventListener('wd-deck-open', start);
  window.addEventListener('wd-deck-close', stop);
})();
