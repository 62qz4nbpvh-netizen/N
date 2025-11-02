<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>Chat with Sister Bot</title>
<style>
  body{margin:0;font-family:Arial,sans-serif;background:#0f1724;color:#eaf0f8;display:flex;flex-direction:column;min-height:100vh}
  header{padding:16px;border-bottom:1px solid rgba(255,255,255,0.05)}
  h1{margin:0;font-size:18px}
  .container{display:flex;flex:1;padding:16px;gap:12px}
  .left{flex:1;display:flex;flex-direction:column}
  #chat{flex:1;overflow:auto;padding:12px;display:flex;flex-direction:column;gap:8px;background:rgba(255,255,255,0.02);border-radius:12px}
  footer{display:flex;gap:6px;padding-top:8px}
  input[type=text]{flex:1;padding:8px;border-radius:6px;border:1px solid rgba(255,255,255,0.05);background:rgba(255,255,255,0.02);color:inherit}
  button{padding:8px 10px;border-radius:6px;border:none;background:#f7b500;color:#0b1220;cursor:pointer}
  .msg{display:flex;gap:8px;align-items:flex-start}
  .me{flex-direction:row-reverse}
  .bubble{background:rgba(255,255,255,0.02);padding:8px;border-radius:8px;max-width:70%}
  .me .bubble{background:linear-gradient(90deg,#0b5a8a,#07627a)}
  .meta{font-size:12px;color:#9aa4b2;margin-bottom:4px}
  img{display:block;margin-top:6px;border-radius:6px;max-width:200px;max-height:150px}
  i{color:#f7b500}
</style>
</head>
<body>
<header>
  <h1>Sister Bot Chat</h1>
</header>
<div class="container">
  <div class="left">
    <div id="chat"></div>
    <footer>
      <input id="userInput" type="text" placeholder="Say something..." />
      <button id="sendBtn">Send</button>
    </footer>
  </div>
  <div class="right" style="width:250px;display:flex;flex-direction:column;gap:12px">
    <div style="background:rgba(255,255,255,0.02);padding:10px;border-radius:12px">
      <label>Name:</label><br>
      <input id="sisterName" type="text" value="Ava">
      <br><label>Tone:</label><br>
      <select id="sisterTone">
        <option value="playful">Playful & supportive</option>
        <option value="sassy">Sassy & blunt</option>
        <option value="calm">Calm & thoughtful</option>
        <option value="goofy">Goofy & silly</option>
      </select>
      <br><label>Bio:</label><br>
      <textarea id="sisterBio">I'm Ava — your sister. I roast you, care, and help with memes.</textarea>
      <br><label>OpenAI Key (required for chat + images):</label><br>
      <input id="openaiKey" type="text" placeholder="sk-...">
    </div>
  </div>
</div>
<script>
const chatEl = document.getElementById('chat');
const inputEl = document.getElementById('userInput');
const sendBtn = document.getElementById('sendBtn');
const sisterNameEl = document.getElementById('sisterName');
const sisterToneEl = document.getElementById('sisterTone');
const sisterBioEl = document.getElementById('sisterBio');
const openaiKeyEl = document.getElementById('openaiKey');

let memory = [];

function namePlaceholder(){ return sisterNameEl.value || 'Sister'; }

async function generateImage(promptText){
  const key = openaiKeyEl.value.trim();
  if(!key){
    const img = document.createElement('img');
    img.src = `https://via.placeholder.com/200x150.png?text=${encodeURIComponent(promptText)}`;
    return img;
  }
  try{
    const res = await fetch('https://api.openai.com/v1/images/generations',{
      method:'POST',
      headers:{'Content-Type':'application/json','Authorization':'Bearer '+key},
      body: JSON.stringify({
        prompt: `A friendly cartoon of your sister chatbot in: ${promptText}, bright, clear, detailed`,
        n:1,
        size:"256x256"
      })
    });
    const data = await res.json();
    const url = data.data[0].url;
    const img = document.createElement('img');
    img.src = url;
    return img;
  }catch(e){
    console.error(e);
    const img = document.createElement('img');
    img.src = `https://via.placeholder.com/200x150.png?text=${encodeURIComponent(promptText)}`;
    return img;
  }
}

function processChatText(text){
  const parts = text.split(/(\(.*?\))/g);
  return parts.map(part=>{
    if(part.startsWith('(') && part.endsWith(')')){
      const desc = part.slice(1,-1).trim();
      const placeholder = document.createElement('span');
      placeholder.textContent = '…generating image…';
      generateImage(desc).then(img=>{placeholder.replaceWith(img);});
      return placeholder;
    }
    const span = document.createElement('span');
    span.innerHTML = part.replace(/\*(.*?)\*/g,'<i>$1</i>');
    return span;
  });
}

function appendMessage(role,text){
  const wrap = document.createElement('div');
  wrap.className = 'msg'+(role==='me'?' me':'');
  const bubble = document.createElement('div'); bubble.className='bubble';
  const meta = document.createElement('div'); meta.className='meta';
  meta.textContent = role==='me'?'You':namePlaceholder();
  bubble.appendChild(meta);
  const content = document.createElement('div');
  processChatText(text).forEach(n=>content.appendChild(n));
  bubble.appendChild(content);
  wrap.appendChild(bubble);
  chatEl.appendChild(wrap);
  chatEl.scrollTop = chatEl.scrollHeight;
}

async function sendMessage(){
  const text = inputEl.value.trim();
  if(!text) return;
  appendMessage('me',text);
  inputEl.value='';

  const key = openaiKeyEl.value.trim();
  let reply = '';

  if(key){
    try {
      const messages = [
        {role:'system', content:`You are ${namePlaceholder()}, a ${sisterToneEl.value} sister chatbot. Respond naturally. Stage directions *…* should be kept, images (… ) should be noted for inline generation.`},
        ...memory
      ];
      messages.push({role:'user',content:text});
      const res = await fetch('https://api.openai.com/v1/chat/completions',{
        method:'POST',
        headers:{
          'Content-Type':'application/json',
          'Authorization':'Bearer '+key
        },
        body: JSON.stringify({
          model:'gpt-3.5-turbo',
          messages:messages,
          max_tokens:300
        })
      });
      const data = await res.json();
      reply = data.choices[0].message.content;
      memory.push({role:'user',text:text});
      memory.push({role:'sister',text:reply});
    } catch(e){
      console.error(e);
      reply = "Oops, couldn't reach the AI, using fallback.";
    }
  } else {
    reply = "Enter your OpenAI key for real responses!";
  }

  await new Promise(r=>setTimeout(r,350+Math.random()*700));
  appendMessage('sister',reply);
}

sendBtn.addEventListener('click',sendMessage);
inputEl.addEventListener('keydown',e=>{if(e.key==='Enter')sendMessage();});

// welcome
appendMessage('sister','Hi! I am '+namePlaceholder()+'. Talk to me! Use *(…)* for stage directions, and anything in (… ) for images.');
</script>
</body>
</html>