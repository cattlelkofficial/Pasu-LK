import type { RealtimeChannel } from '@supabase/supabase-js'
import { supabase } from '../lib/supabase'
import { cattle } from '../data'

export type ConversationParticipant = {
  user_id: string
  profiles?: { full_name: string | null; availability_status: string | null } | null
}

export type Conversation = {
  id: string
  listing_id: string
  last_message_at: string | null
  blocked_at?: string | null
  blocked_by?: string | null
  ai_handover_at?: string | null
  cow_listings: { title: string; asking_price_lkr: number; seller_id: string } | null
  conversation_participants: ConversationParticipant[]
}

export type Message = {
  id: string
  conversation_id: string
  sender_id: string | null
  sender_type: 'human' | 'ai' | 'system'
  body: string
  attachment_path: string | null
  attachment_name: string | null
  sent_at: string
  ai_label: string | null
}

export type AiReplySettings = {
  ai_assistant_enabled: boolean
  ai_auto_reply_enabled: boolean
  ai_reply_timeout_seconds: number
}

const DEMO_CONVOS_KEY = 'pasu_demo_conversations'
const DEMO_MESSAGES_KEY = 'pasu_demo_messages'
const isUUID = (str: string) =>
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(str)

function getDemoConversations(): Conversation[] {
  try {
    return JSON.parse(localStorage.getItem(DEMO_CONVOS_KEY) || '[]')
  } catch {
    return []
  }
}

function getDemoMessages(conversationId: string): Message[] {
  try {
    const all = JSON.parse(localStorage.getItem(DEMO_MESSAGES_KEY) || '{}')
    return all[conversationId] || []
  } catch {
    return []
  }
}

function saveDemoMessage(conversationId: string, message: Message) {
  try {
    const all = JSON.parse(localStorage.getItem(DEMO_MESSAGES_KEY) || '{}')
    all[conversationId] = all[conversationId] || []
    all[conversationId].push(message)
    localStorage.setItem(DEMO_MESSAGES_KEY, JSON.stringify(all))

    const convos = getDemoConversations()
    const target = convos.find(c => c.id === conversationId)
    if (target) {
      target.last_message_at = message.sent_at
      localStorage.setItem(DEMO_CONVOS_KEY, JSON.stringify(convos))
    }
  } catch {
    /* ignore */
  }
}

export async function getCurrentUserId(): Promise<string | null> {
  if (!supabase) return 'local-user-id'
  const { data, error } = await supabase.auth.getUser()
  if (error) return null
  return data.user?.id || null
}

export async function listConversations(): Promise<Conversation[]> {
  if (!supabase) return getDemoConversations()
  const { data, error } = await supabase
    .from('conversations')
    .select(
      'id,listing_id,last_message_at,blocked_at,blocked_by,ai_handover_at,cow_listings(title,asking_price_lkr,seller_id),conversation_participants(user_id,profiles(full_name,availability_status))',
    )
    .order('last_message_at', { ascending: false, nullsFirst: false })
  if (error) throw error
  return (data || []) as unknown as Conversation[]
}

export async function createConversation(listingId: string): Promise<string> {
  if (!supabase) {
    const cow = cattle.find(c => c.id === listingId)
    const existing = getDemoConversations().find(c => c.listing_id === listingId)
    if (existing) return existing.id

    const demoId = 'demo-' + (listingId || 'inquiry')
    const newDemo: Conversation = {
      id: demoId,
      listing_id: listingId,
      last_message_at: new Date().toISOString(),
      cow_listings: {
        title: cow?.title || 'Dairy Cattle',
        asking_price_lkr: cow?.price || 350000,
        seller_id: 'demo-seller-id',
      },
      conversation_participants: [
        { user_id: 'local-user-id', profiles: { full_name: 'You', availability_status: 'online' } },
        {
          user_id: 'demo-seller-id',
          profiles: { full_name: cow?.seller || 'Pasu Farmer', availability_status: 'online' },
        },
      ],
    }

    const convos = getDemoConversations()
    convos.unshift(newDemo)
    localStorage.setItem(DEMO_CONVOS_KEY, JSON.stringify(convos))

    saveDemoMessage(demoId, {
      id: 'demo-msg-welcome-' + Date.now(),
      conversation_id: demoId,
      sender_id: 'demo-seller-id',
      sender_type: 'human',
      body: `Ayubowan! Thank you for your interest in ${cow?.title || 'this cattle'}. Ask about milk records, health history, or arrange a farm visit.`,
      attachment_path: null,
      attachment_name: null,
      sent_at: new Date().toISOString(),
      ai_label: null,
    })
    return demoId
  }

  if (!isUUID(listingId)) {
    throw new Error('Private messaging is available on live approved listings only.')
  }

  const { data, error } = await supabase.rpc('create_conversation', { target_listing: listingId })
  if (error) throw error
  return data as string
}

export async function getMessages(conversationId: string): Promise<Message[]> {
  if (!supabase) return getDemoMessages(conversationId)
  const { data, error } = await supabase
    .from('messages')
    .select('*')
    .eq('conversation_id', conversationId)
    .order('sent_at', { ascending: true })
  if (error) throw error
  return (data || []) as Message[]
}

export async function sendMessage(
  conversationId: string,
  body: string,
  file?: File,
): Promise<Message> {
  const userId = await getCurrentUserId()
  const trimmedBody = body.trim()
  if (!trimmedBody && !file) {
    throw new Error('Write a message or attach an image.')
  }
  const effectiveBody = trimmedBody || (file ? `Shared image: ${file.name}` : '')

  if (!supabase) {
    const msgId = 'msg-' + Date.now()
    const newMsg: Message = {
      id: msgId,
      conversation_id: conversationId,
      sender_id: userId,
      sender_type: 'human',
      body: effectiveBody,
      attachment_path: file ? URL.createObjectURL(file) : null,
      attachment_name: file?.name || null,
      sent_at: new Date().toISOString(),
      ai_label: null,
    }
    saveDemoMessage(conversationId, newMsg)
    return newMsg
  }

  if (!userId) throw new Error('You must be signed in to send messages.')

  let attachmentPath: string | null = null
  if (file) {
    if (!file.type.startsWith('image/') || file.size > 5 * 1024 * 1024) {
      throw new Error('Please attach an image under 5 MB.')
    }
    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, '_')
    attachmentPath = `${userId}/${conversationId}/${crypto.randomUUID()}-${safeName}`
    const upload = await supabase.storage
      .from('message-attachments')
      .upload(attachmentPath, file, { contentType: file.type })
    if (upload.error) throw upload.error
  }

  const { data, error } = await supabase
    .from('messages')
    .insert({
      conversation_id: conversationId,
      sender_id: userId,
      sender_type: 'human',
      body: effectiveBody,
      attachment_path: attachmentPath,
      attachment_name: file?.name || null,
    })
    .select('*')
    .single()
  if (error) throw error
  return data as Message
}

export async function markMessageRead(messageId: string) {
  if (!supabase) return
  const userId = await getCurrentUserId()
  if (!userId) return
  const { error } = await supabase
    .from('message_read_receipts')
    .upsert({ message_id: messageId, user_id: userId }, { onConflict: 'message_id,user_id', ignoreDuplicates: true })
  if (error) throw error
}

export async function markMessagesRead(messageIds: string[]) {
  if (!supabase || !messageIds.length) return
  const userId = await getCurrentUserId()
  if (!userId) return
  const rows = messageIds.map(messageId => ({ message_id: messageId, user_id: userId }))
  const { error } = await supabase
    .from('message_read_receipts')
    .upsert(rows, { onConflict: 'message_id,user_id', ignoreDuplicates: true })
  if (error) throw error
}

export async function getUnreadCount(conversationId: string, userId: string) {
  if (!supabase) return 0
  const { data: incoming, error } = await supabase
    .from('messages')
    .select('id')
    .eq('conversation_id', conversationId)
    .or(`sender_id.neq.${userId},sender_id.is.null`)
  if (error) throw error
  if (!incoming?.length) return 0
  const { data: receipts, error: receiptError } = await supabase
    .from('message_read_receipts')
    .select('message_id')
    .eq('user_id', userId)
    .in(
      'message_id',
      incoming.map(message => message.id),
    )
  if (receiptError) throw receiptError
  const read = new Set((receipts || []).map(receipt => receipt.message_id))
  return incoming.filter(message => !read.has(message.id)).length
}

export async function blockConversation(conversationId: string) {
  if (!supabase) throw new Error('Messaging is unavailable until Supabase is configured.')
  const { error } = await supabase.rpc('block_conversation', {
    target_conversation: conversationId,
  })
  if (error) throw error
}

export async function reportConversation(conversationId: string, reason: string) {
  if (!supabase) throw new Error('Messaging is unavailable until Supabase is configured.')
  const userId = await getCurrentUserId()
  if (!userId) throw new Error('You must be signed in to report a conversation.')
  const trimmed = reason.trim()
  if (trimmed.length < 2) throw new Error('Please explain what happened before submitting.')
  const { error } = await supabase.from('user_reports').insert({
    reported_conversation_id: conversationId,
    reported_by: userId,
    category: 'inappropriate_messages',
    description: trimmed,
  })
  if (error) throw error
}

export async function handoverConversation(conversationId: string) {
  if (!supabase) throw new Error('Messaging is unavailable until Supabase is configured.')
  const { error } = await supabase.rpc('handover_conversation', {
    target_conversation: conversationId,
  })
  if (error) throw error
  await updateAiSettings({
    ai_assistant_enabled: false,
    ai_auto_reply_enabled: false,
    ai_reply_timeout_seconds: 300,
  })
}

export async function updatePresence(status: 'online' | 'away' | 'offline') {
  if (!supabase) return
  const userId = await getCurrentUserId()
  if (!userId) return
  await Promise.all([
    supabase
      .from('user_presence')
      .upsert({ user_id: userId, status, last_seen_at: new Date().toISOString() }),
    supabase.from('profiles').update({ availability_status: status }).eq('id', userId),
  ])
}

export async function getMyAiSettings(): Promise<AiReplySettings> {
  const defaults: AiReplySettings = {
    ai_assistant_enabled: false,
    ai_auto_reply_enabled: false,
    ai_reply_timeout_seconds: 300,
  }
  if (!supabase) return defaults
  const userId = await getCurrentUserId()
  if (!userId) return defaults
  const { data, error } = await supabase
    .from('profiles')
    .select('ai_assistant_enabled,ai_auto_reply_enabled,ai_reply_timeout_seconds')
    .eq('id', userId)
    .maybeSingle()
  if (error || !data) return defaults
  return {
    ai_assistant_enabled: Boolean(data.ai_assistant_enabled),
    ai_auto_reply_enabled: Boolean(data.ai_auto_reply_enabled),
    ai_reply_timeout_seconds: Number(data.ai_reply_timeout_seconds || 300),
  }
}

export async function updateAiSettings(settings: AiReplySettings) {
  if (!supabase) throw new Error('Messaging is unavailable until Supabase is configured.')
  const userId = await getCurrentUserId()
  if (!userId) throw new Error('You must be signed in to update AI settings.')
  const timeout = Math.min(86400, Math.max(60, Math.round(settings.ai_reply_timeout_seconds)))
  const { error } = await supabase
    .from('profiles')
    .update({ ...settings, ai_reply_timeout_seconds: timeout })
    .eq('id', userId)
  if (error) throw error
}

export function subscribeToConversation(
  conversationId: string,
  onMessage: (message: Message) => void,
): RealtimeChannel | null {
  if (!supabase) return null
  return supabase
    .channel(`conversation:${conversationId}`)
    .on(
      'postgres_changes',
      {
        event: 'INSERT',
        schema: 'public',
        table: 'messages',
        filter: `conversation_id=eq.${conversationId}`,
      },
      payload => onMessage(payload.new as Message),
    )
    .subscribe()
}

export function subscribeToTyping(
  channel: RealtimeChannel,
  onTyping: (userId: string, isTyping: boolean) => void,
) {
  channel.on('broadcast', { event: 'typing' }, payload => {
    if (payload.payload?.userId) {
      onTyping(payload.payload.userId as string, Boolean(payload.payload.isTyping))
    }
  })
}

export async function broadcastTyping(
  channel: RealtimeChannel,
  userId: string,
  isTyping: boolean,
) {
  await channel.send({ type: 'broadcast', event: 'typing', payload: { userId, isTyping } })
}

export async function getAttachmentUrl(path: string) {
  if (!path) return null
  if (path.startsWith('blob:') || path.startsWith('data:') || path.startsWith('http')) return path
  if (!supabase) return null
  const { data, error } = await supabase.storage
    .from('message-attachments')
    .createSignedUrl(path, 3600)
  if (error) throw error
  return data.signedUrl
}
