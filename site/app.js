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
let feedChannel = null;
let toastTimer;
const openCommentThreads = new Set();

function message(id, text = '') { $(id).textContent = text; }
function setConnection(text, state = '') {
  const el = $('connection-status');
  el.classList.toggle('is-offline', state === 'offline');
  el.querySelector('span').textContent = text;
}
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
  $('account-title').textContent = mode === 'signup' ? 'Make a little space for yourself.' : 'Welcome back.';
  $('forgot-password').classList.toggle('hidden', mode !== 'signin');
  message('auth-message');
}
function setAccount(user) {
  currentUser = user;
  const signedIn = Boolean(user);
  $('auth-form').classList.toggle('hidden', signedIn);
  $('account-footer').classList.toggle('hidden', signedIn);
  $('forgot-password').classList.toggle('hidden', signedIn || mode === 'signup');
  $('signout').classList.toggle('hidden', !signedIn);
  $('session-label').classList.toggle('hidden', !signedIn);
  $('session-label').textContent = signedIn ? `Signed in as ${user.user_metadata?.display_name || user.email}` : '';
  $('open-account').textContent = signedIn ? 'Your account' : 'Sign in';
  $('new-post').disabled = !signedIn || !db;
  $('empty-signin').classList.toggle('hidden', signedIn);
  if (signedIn) $('account-title').textContent = 'You’re connected.';
  else setMode('signin');
}
function postCard(post, reportCount = 0) {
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
  if (post.status === 'published') {
    const threadButton = document.createElement('button'); threadButton.type = 'button'; threadButton.className = 'text-button'; threadButton.textContent = 'Replies & conversation';
    const thread = document.createElement('section'); thread.className = `comment-thread ${openCommentThreads.has(post.id) ? '' : 'hidden'}`; thread.dataset.postId = post.id; thread.setAttribute('aria-label','Replies to this post');
    threadButton.setAttribute('aria-expanded',String(openCommentThreads.has(post.id)));
    threadButton.addEventListener('click', async () => {
      const opening = thread.classList.contains('hidden');
      thread.classList.toggle('hidden', !opening); threadButton.setAttribute('aria-expanded',String(opening));
      if (opening) { openCommentThreads.add(post.id); await loadComments(post.id, thread); }
      else openCommentThreads.delete(post.id);
    });
    article.append(threadButton,thread);
    if (openCommentThreads.has(post.id)) loadComments(post.id,thread);
  }
  const bottom = document.createElement('div'); bottom.className = 'post-bottom';
  const privacy = document.createElement('span'); privacy.textContent = post.status === 'pending' ? 'Only you can see this while it is reviewed.' : 'Shared with the community'; bottom.append(privacy);
  if (post.status === 'published' && post.author_id !== currentUser?.id) {
    const report = document.createElement('button'); report.type = 'button'; report.className = 'text-button'; report.textContent = 'Report'; report.addEventListener('click', () => reportPost(post.id)); bottom.append(report);
  }
  if (post.author_id === currentUser?.id) {
    const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'text-button'; remove.textContent = 'Delete'; remove.addEventListener('click', () => deletePost(post.id)); bottom.append(remove);
  }
  if (reportCount > 0) { const reports = document.createElement('span'); reports.textContent = `${reportCount} report${reportCount === 1 ? '' : 's'}`; bottom.append(reports); }
  article.append(bottom); return article;
}
async function loadFeed() {
  if (!db || !currentUser) return;
  const { data, error } = await db.from('community_posts').select('id,author_id,author_alias,topic,body,status,created_at').order('created_at', {ascending:false}).limit(50);
  if (error) { setConnection('Community service is temporarily unavailable', 'offline'); return; }
  feed.querySelectorAll('.post-card:not(.starter-card)').forEach((n) => n.remove());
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
function commentCard(comment) {
  const row = document.createElement('article'); row.className = 'comment-card';
  const head = document.createElement('div'); head.className = 'comment-top';
  const author = document.createElement('strong'); author.textContent = comment.author_alias || 'Community member';
  const date = document.createElement('span'); date.textContent = new Date(comment.created_at).toLocaleDateString(undefined,{month:'short',day:'numeric'});
  head.append(author,date);
  if (comment.status === 'pending') { const pending = document.createElement('span'); pending.className = 'post-mark'; pending.textContent = 'IN REVIEW'; head.append(pending); }
  row.append(head);
  const body = document.createElement('p'); body.textContent = comment.body; row.append(body);
  const actions = document.createElement('div'); actions.className = 'comment-actions';
  if (comment.status === 'published' && comment.author_id !== currentUser?.id) {
    const report = document.createElement('button'); report.type = 'button'; report.className = 'text-button'; report.textContent = 'Report'; report.addEventListener('click', () => reportComment(comment.id)); actions.append(report);
  }
  if (comment.author_id === currentUser?.id) {
    const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'text-button'; remove.textContent = 'Delete'; remove.addEventListener('click', () => deleteComment(comment.id)); actions.append(remove);
  }
  if (actions.childElementCount) row.append(actions);
  return row;
}
async function loadComments(postId, thread) {
  const { data, error } = await db.from('community_comments').select('id,post_id,author_id,author_alias,body,status,created_at').eq('post_id',postId).order('created_at',{ascending:true}).limit(100);
  thread.replaceChildren();
  if (error) { const note = document.createElement('p'); note.textContent = 'Replies could not load right now.'; thread.append(note); return; }
  const list = document.createElement('div'); list.className = 'comment-list';
  (data || []).forEach((comment) => list.append(commentCard(comment)));
  if (!data?.length) { const note = document.createElement('p'); note.className = 'comment-empty'; note.textContent = 'No replies yet. Start the conversation.'; list.append(note); }
  thread.append(list);
  const form = document.createElement('form'); form.className = 'comment-form';
  const label = document.createElement('label'); label.textContent = 'Your reply';
  const field = document.createElement('textarea'); field.rows = 3; field.maxLength = 500; field.minLength = 2; field.required = true; field.placeholder = 'Add a thought. Keep personal details private.';
  label.append(field);
  const submit = document.createElement('button'); submit.className = 'button button-primary'; submit.type = 'submit'; submit.textContent = 'Send for review';
  const status = document.createElement('span'); status.className = 'comment-status'; status.setAttribute('role','status');
  form.append(label,submit,status);
  form.addEventListener('submit', async (event) => {
    event.preventDefault(); if (!currentUser) return;
    submit.disabled = true; status.textContent = 'Sending…';
    const { error:insertError } = await db.from('community_comments').insert({post_id:postId,author_id:currentUser.id,body:field.value.trim(),status:'pending'});
    submit.disabled = false;
    if (insertError) { status.textContent = 'The reply was not sent. Try again.'; return; }
    field.value = ''; status.textContent = 'Sent for moderator review.'; await loadComments(postId,thread);
  });
  thread.append(form);
}
async function reportComment(commentId) {
  const reason = prompt('Why are you reporting this reply? Enter unsafe, bullying, spam, personal_information, or other.');
  if (!reason) return;
  const allowed = ['unsafe','bullying','spam','personal_information','other'];
  if (!allowed.includes(reason.trim().toLowerCase())) { toast('Choose one of the listed report reasons.'); return; }
  const { error } = await db.from('community_comment_reports').insert({comment_id:commentId,reason:reason.trim().toLowerCase()});
  toast(error ? 'That report could not be sent.' : 'Thanks. The report has been recorded for moderator review.');
}
async function deleteComment(id) {
  if (!confirm('Delete this reply? This cannot be undone.')) return;
  const { error } = await db.from('community_comments').delete().eq('id',id);
  if (error) toast('The reply could not be deleted.');
  else { toast('Reply deleted.'); for (const postId of openCommentThreads) { const thread = feed.querySelector(`[data-post-id="${postId}"]`); if (thread) await loadComments(postId,thread); } }
}
async function deletePost(id) {
  if (!confirm('Delete this post? This cannot be undone.')) return;
  const { error } = await db.from('community_posts').delete().eq('id',id);
  if (error) toast('The post could not be deleted.'); else { toast('Post deleted.'); await loadFeed(); }
}
async function moderatePost(id, status) {
  const { error } = await db.from('community_posts').update({status}).eq('id', id);
  if (error) { toast('The post could not be updated.'); return; }
  await Promise.all([loadFeed(), loadModeration()]);
  toast(status === 'published' ? 'Post shared with the community.' : 'Post removed from the review queue.');
}
async function moderateComment(id, status) {
  const { error } = await db.from('community_comments').update({status}).eq('id',id);
  if (error) { toast('The reply could not be updated.'); return; }
  await Promise.all([loadFeed(),loadModeration()]);
  toast(status === 'published' ? 'Reply shared with the community.' : 'Reply removed from the review queue.');
}
function moderationCard(post, reports) {
  const card = document.createElement('article'); card.className = 'moderation-card';
  const heading = document.createElement('strong'); heading.textContent = `${post.author_alias} · ${post.topic}`; card.append(heading);
  const body = document.createElement('p'); body.textContent = post.body; card.append(body);
  const reportRows = reports.filter((r) => r.post_id === post.id);
  if (reportRows.length) { const count = document.createElement('p'); count.className = 'moderation-report'; count.textContent = `Reports: ${reportRows.map((r) => r.reason).join(', ')}`; card.append(count); }
  const actions = document.createElement('div'); actions.className = 'moderation-actions';
  const approve = document.createElement('button'); approve.type = 'button'; approve.className = 'button button-primary'; approve.textContent = post.status === 'published' ? 'Keep published' : 'Publish'; approve.disabled = post.status === 'published'; approve.addEventListener('click', () => moderatePost(post.id, 'published'));
  const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'button button-quiet'; remove.textContent = 'Remove'; remove.addEventListener('click', () => moderatePost(post.id, 'removed'));
  actions.append(approve, remove); card.append(actions); return card;
}
async function loadModeration() {
  if (!db || !currentUser) return;
  const { data:roles, error:roleError } = await db.from('staff_roles').select('role');
  const staff = !roleError && (roles || []).some((r) => ['moderator','admin'].includes(r.role));
  $('staff-panel').classList.toggle('hidden', !staff);
  if (!staff) return;
  const [pending, reports, pendingComments, commentReports] = await Promise.all([
    db.from('community_posts').select('id,author_id,author_alias,topic,body,status,created_at').eq('status','pending').order('created_at',{ascending:true}).limit(50),
    db.from('post_reports').select('id,post_id,reason,created_at').order('created_at',{ascending:true}).limit(100),
    db.from('community_comments').select('id,post_id,author_id,author_alias,body,status,created_at').eq('status','pending').order('created_at',{ascending:true}).limit(100),
    db.from('community_comment_reports').select('id,comment_id,reason,created_at').order('created_at',{ascending:true}).limit(100),
  ]);
  const list = $('moderation-list'); list.replaceChildren();
  if (pending.error || reports.error || pendingComments.error || commentReports.error) { const p = document.createElement('p'); p.textContent = 'The review queue could not load.'; list.append(p); return; }
  const reportRows = reports.data || [];
  const reportedIds = [...new Set(reportRows.map((r) => r.post_id))];
  const commentReportRows = commentReports.data || [];
  const reportedCommentIds = [...new Set(commentReportRows.map((r) => r.comment_id))];
  let reportedPosts = [];
  let reportedComments = [];
  if (reportedIds.length) {
    const reported = await db.from('community_posts').select('id,author_id,author_alias,topic,body,status,created_at').in('id',reportedIds);
    if (reported.error) { const p = document.createElement('p'); p.textContent = 'Reported posts could not load.'; list.append(p); return; }
    reportedPosts = reported.data || [];
  }
  if (reportedCommentIds.length) {
    const reported = await db.from('community_comments').select('id,post_id,author_id,author_alias,body,status,created_at').in('id',reportedCommentIds);
    if (reported.error) { const p = document.createElement('p'); p.textContent = 'Reported replies could not load.'; list.append(p); return; }
    reportedComments = reported.data || [];
  }
  const posts = [...new Map([...(pending.data || []), ...reportedPosts].map((post) => [post.id,post])).values()];
  const comments = [...new Map([...(pendingComments.data || []), ...reportedComments].map((comment) => [comment.id,comment])).values()];
  if (!posts.length && !comments.length) { const p = document.createElement('p'); p.textContent = 'Nothing is waiting for review.'; list.append(p); return; }
  posts.forEach((post) => list.append(moderationCard(post, reportRows)));
  comments.forEach((comment) => list.append(moderationCommentCard(comment,commentReportRows)));
}
function moderationCommentCard(comment, reports) {
  const card = document.createElement('article'); card.className = 'moderation-card';
  const heading = document.createElement('strong'); heading.textContent = `${comment.author_alias} · Community reply`; card.append(heading);
  const body = document.createElement('p'); body.textContent = comment.body; card.append(body);
  const reportRows = reports.filter((r) => r.comment_id === comment.id);
  if (reportRows.length) { const count = document.createElement('p'); count.className = 'moderation-report'; count.textContent = `Reports: ${reportRows.map((r) => r.reason).join(', ')}`; card.append(count); }
  const actions = document.createElement('div'); actions.className = 'moderation-actions';
  const approve = document.createElement('button'); approve.type = 'button'; approve.className = 'button button-primary'; approve.textContent = comment.status === 'published' ? 'Keep published' : 'Publish'; approve.disabled = comment.status === 'published'; approve.addEventListener('click', () => moderateComment(comment.id,'published'));
  const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'button button-quiet'; remove.textContent = 'Remove'; remove.addEventListener('click', () => moderateComment(comment.id,'removed'));
  actions.append(approve,remove); card.append(actions); return card;
}
function startLiveFeed() {
  if (!db || !currentUser) return;
  if (feedChannel) db.removeChannel(feedChannel);
  feedChannel = db.channel('care-connect-community-feed')
    .on('postgres_changes', {event:'*',schema:'public',table:'community_posts'}, async () => {
      await Promise.all([loadFeed(), loadModeration()]);
    })
    .on('postgres_changes', {event:'*',schema:'public',table:'community_comments'}, async () => {
      await Promise.all([loadFeed(), loadModeration()]);
    })
    .subscribe((status) => {
      if (status === 'SUBSCRIBED') setConnection('Live community · changes appear here', 'online');
      else if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') setConnection('Live updates are reconnecting', 'offline');
    });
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
  event.preventDefault(); if (!db) return message('auth-message','The shared service is not configured. Please contact the project team.');
  const button = $('auth-submit'); button.disabled = true; message('auth-message','Connecting securely…');
  const email = $('email').value.trim(); const password = $('password').value;
  try {
    const result = mode === 'signup'
      ? await db.auth.signUp({email,password,options:{data:{display_name:$('display-name').value.trim()}}})
      : await db.auth.signInWithPassword({email,password});
    if (result.error) { message('auth-message',result.error.message); return; }
    if (mode === 'signup' && !result.data.session) { message('auth-message','Check your email to confirm your account, then sign in here.'); return; }
    message('auth-message',''); setAccount(result.data.user); await Promise.all([loadFeed(),loadModeration()]); startLiveFeed(); toast(mode === 'signup' ? 'Your account is ready.' : 'Welcome back.');
  } catch (_) { message('auth-message','We could not connect. Check your internet connection and try again.'); }
  finally { button.disabled = false; }
});
$('forgot-password').addEventListener('click', async () => {
  const email = $('email').value.trim();
  if (!email) return message('auth-message','Enter your email address first.');
  const { error } = await db.auth.resetPasswordForEmail(email, {redirectTo:window.location.origin + window.location.pathname});
  message('auth-message',error ? 'We could not send a reset link. Check the address and try again.' : 'If an account uses that email, a password reset link has been sent.');
});
$('signout').addEventListener('click', async () => {
  if (!db) return;
  const { error } = await db.auth.signOut();
  if (error) { toast('Could not sign out. Try again.'); return; }
  if (feedChannel) { await db.removeChannel(feedChannel); feedChannel = null; }
  setAccount(null); feed.querySelectorAll('.post-card:not(.starter-card)').forEach((n) => n.remove()); emptyFeed.classList.remove('hidden'); $('staff-panel').classList.add('hidden'); setConnection('Sign in to join the shared community'); toast('Signed out.');
});
$('post-form').addEventListener('submit', async (event) => {
  event.preventDefault(); if (!db || !currentUser) return;
  const button = $('post-form').querySelector('[type="submit"]'); button.disabled = true; message('post-message','Sending for moderator review…');
  const { error } = await db.from('community_posts').insert({author_id:currentUser.id,topic:$('post-topic').value,body:$('post-body').value.trim(),status:'pending'});
  button.disabled = false;
  if (error) { message('post-message','The post was not sent. Please try again.'); return; }
  $('post-dialog').close(); $('post-form').reset(); message('post-message'); await loadFeed(); toast('Sent for community review.');
});

if (!db) {
  $('auth-submit').disabled = true;
  message('auth-message','The shared service is not configured. Please contact the project team.');
  $('new-post').disabled = true;
  setConnection('Community connection unavailable', 'offline');
} else {
  db.auth.getSession().then(async ({data,error}) => {
    if (error) throw error;
    setAccount(data.session?.user || null);
    if (data.session?.user) { await Promise.all([loadFeed(),loadModeration()]); startLiveFeed(); }
    else setConnection('Sign in to join the shared community');
  }).catch(() => setConnection('Community service is temporarily unavailable', 'offline'));
  db.auth.onAuthStateChange((_event,session) => {
    // Run database calls after the auth callback returns to avoid holding the
    // Supabase auth lock while the Data API refreshes the user's session.
    window.setTimeout(async () => {
      if (!session?.user) {
        currentUser = null;
        if (feedChannel) { await db.removeChannel(feedChannel); feedChannel = null; }
        setAccount(null); $('staff-panel').classList.add('hidden'); setConnection('Sign in to join the shared community');
        return;
      }
      setAccount(session.user);
      await Promise.all([loadFeed(),loadModeration()]); startLiveFeed();
    }, 0);
  });
}
