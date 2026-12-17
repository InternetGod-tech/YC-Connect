import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const config = window.CARE_CONNECT_CONFIG || {};
const configured = /^https:\/\/[\w.-]+\.supabase\.co$/.test(config.supabaseUrl || '') && (config.supabaseAnonKey || '').length > 20;
const db = configured ? createClient(config.supabaseUrl, config.supabaseAnonKey) : null;
const $ = (id) => document.getElementById(id);
const feed = $('feed');
const emptyFeed = $('empty-feed');
let currentUser = null;
let currentTopic = 'All';
let mode = 'signin';
let toastTimer;

function message(id, text = '') { $(id).textContent = text; }
function toast(text) {
  const el = $('toast'); el.textContent = text; el.classList.add('show');
  clearTimeout(toastTimer); toastTimer = setTimeout(() => el.classList.remove('show'), 3600);
}
function setMode(next) {
  mode = next;
  document.querySelectorAll('.account-mode').forEach((b) => b.classList.toggle('selected', b.dataset.mode === mode));
  $('display-name-wrap').classList.toggle('hidden', mode !== 'signup');
  $('display-name').required = mode === 'signup';
  $('password').autocomplete = mode === 'signup' ? 'new-password' : 'current-password';
  $('auth-submit').innerHTML = mode === 'signup' ? 'Create account <span aria-hidden="true">→</span>' : 'Sign in <span aria-hidden="true">→</span>';
  $('account-title').textContent = mode === 'signup' ? 'Make a little space for yourself' : 'Welcome back';
  message('auth-message');
}
function setAccount(user) {
  currentUser = user;
  const signedIn = Boolean(user);
  $('auth-form').classList.toggle('hidden', signedIn);
  $('account-footer').classList.toggle('hidden', signedIn);
  $('signout').classList.toggle('hidden', !signedIn);
  $('session-label').classList.toggle('hidden', !signedIn);
  $('session-label').textContent = signedIn ? `Signed in as ${user.user_metadata?.display_name || user.email}` : '';
  $('open-account').textContent = signedIn ? 'Account' : 'Sign in';
  $('new-post').disabled = !signedIn || !db;
  $('empty-signin').classList.toggle('hidden', signedIn);
  if (signedIn) $('account-title').textContent = 'You’re connected';
  else setMode('signin');
}
function postCard(post) {
  const article = document.createElement('article'); article.className = 'post-card';
  const top = document.createElement('div'); top.className = 'post-top';
  const avatar = document.createElement('div'); avatar.className = `avatar ${post.author_id === currentUser?.id ? 'avatar-lilac' : 'avatar-coral'}`; avatar.textContent = (post.author_alias || 'C').trim().charAt(0).toUpperCase();
  const author = document.createElement('div');
  const name = document.createElement('strong'); name.textContent = post.author_alias || 'Community member';
  const meta = document.createElement('span'); meta.textContent = `${post.topic} · ${new Date(post.created_at).toLocaleDateString(undefined, {month:'short',day:'numeric'})}`;
  author.append(name, meta); top.append(avatar, author);
  if (post.status === 'pending') { const pending = document.createElement('span'); pending.className = 'post-mark'; pending.textContent = 'IN REVIEW'; top.append(pending); }
  article.append(top);
  const body = document.createElement('p'); body.textContent = post.body; article.append(body);
  const bottom = document.createElement('div'); bottom.className = 'post-bottom';
  const privacy = document.createElement('span'); privacy.textContent = post.status === 'pending' ? 'Only you can see this while it is reviewed.' : 'Community post'; bottom.append(privacy);
  if (post.status === 'published' && post.author_id !== currentUser?.id) {
    const report = document.createElement('button'); report.type = 'button'; report.className = 'text-button'; report.textContent = 'Report'; report.addEventListener('click', () => reportPost(post.id)); bottom.append(report);
  }
  if (post.author_id === currentUser?.id) {
    const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'text-button'; remove.textContent = 'Delete'; remove.addEventListener('click', () => deletePost(post.id)); bottom.append(remove);
  }
  article.append(bottom); return article;
}
async function loadFeed() {
  if (!db || !currentUser) return;
  const { data, error } = await db.from('community_posts').select('id,author_id,author_alias,topic,body,status,created_at').order('created_at', {ascending:false}).limit(30);
  if (error) { toast('Could not load the community right now.'); return; }
  feed.querySelectorAll('.post-card:not(.sample-card)').forEach((n) => n.remove());
  const rows = (data || []).filter((p) => currentTopic === 'All' || p.topic === currentTopic);
  rows.forEach((p) => feed.insertBefore(postCard(p), emptyFeed));
  emptyFeed.classList.toggle('hidden', rows.length > 0);
}
async function reportPost(postId) {
  const reason = prompt('Why are you reporting this post? Enter unsafe, bullying, spam, personal_information, or other.');
  if (!reason) return;
  const allowed = ['unsafe','bullying','spam','personal_information','other'];
  if (!allowed.includes(reason.trim().toLowerCase())) { toast('Choose one of the listed report reasons.'); return; }
  const { error } = await db.from('post_reports').insert({post_id:postId,reason:reason.trim().toLowerCase()});
  toast(error ? 'That report could not be sent.' : 'Thanks. The report has been recorded for moderator review.');
}
async function deletePost(id) {
  if (!confirm('Delete this post? This cannot be undone.')) return;
  const { error } = await db.from('community_posts').delete().eq('id',id);
  if (error) toast('The post could not be deleted.'); else { toast('Post deleted.'); await loadFeed(); }
}

document.querySelectorAll('.account-mode').forEach((b) => b.addEventListener('click', () => setMode(b.dataset.mode)));
document.querySelectorAll('.topic-chip').forEach((b) => b.addEventListener('click', async () => {
  currentTopic = b.dataset.topic; document.querySelectorAll('.topic-chip').forEach((n) => n.classList.toggle('active', n === b)); await loadFeed();
}));
$('open-account').addEventListener('click', () => $('account-panel').scrollIntoView({behavior:'smooth',block:'center'}));
$('empty-signin').addEventListener('click', () => { setMode('signup'); $('account-panel').scrollIntoView({behavior:'smooth',block:'center'}); });
$('new-post').addEventListener('click', () => $('post-dialog').showModal());
$('cancel-post').addEventListener('click', () => $('post-dialog').close());
$('post-dialog').querySelector('.dialog-close-row button').addEventListener('click', () => $('post-dialog').close());
$('auth-form').addEventListener('submit', async (event) => {
  event.preventDefault(); if (!db) return message('auth-message','The shared service is not configured yet.');
  const button = $('auth-submit'); button.disabled = true; message('auth-message','Connecting…');
  const email = $('email').value.trim(); const password = $('password').value;
  const result = mode === 'signup'
    ? await db.auth.signUp({email,password,options:{data:{display_name:$('display-name').value.trim()}}})
    : await db.auth.signInWithPassword({email,password});
  button.disabled = false;
  if (result.error) { message('auth-message',result.error.message); return; }
  if (mode === 'signup' && !result.data.session) { message('auth-message','Check your email to confirm your account, then sign in here.'); return; }
  message('auth-message',''); setAccount(result.data.user); await loadFeed(); toast(mode === 'signup' ? 'Account created.' : 'Welcome back.');
});
$('signout').addEventListener('click', async () => { await db.auth.signOut(); setAccount(null); feed.querySelectorAll('.post-card:not(.sample-card)').forEach((n) => n.remove()); emptyFeed.classList.remove('hidden'); toast('Signed out.'); });
$('post-form').addEventListener('submit', async (event) => {
  event.preventDefault(); if (!db || !currentUser) return;
  const button = $('post-form').querySelector('[type="submit"]'); button.disabled = true; message('post-message','Sending for review…');
  const { error } = await db.from('community_posts').insert({author_id:currentUser.id,topic:$('post-topic').value,body:$('post-body').value.trim(),status:'pending'});
  button.disabled = false;
  if (error) { message('post-message','The post was not sent. Please try again.'); return; }
  $('post-dialog').close(); $('post-form').reset(); message('post-message'); await loadFeed(); toast('Sent for moderator review.');
});

if (!db) {
  $('auth-submit').disabled = true;
  message('auth-message','The shared service is being connected. This preview is not accepting accounts yet.');
  $('new-post').disabled = true;
} else {
  db.auth.getSession().then(({data}) => { setAccount(data.session?.user || null); return loadFeed(); });
  db.auth.onAuthStateChange((_event,session) => { setAccount(session?.user || null); loadFeed(); });
}
