import { useEffect, useRef, useState, type FormEvent } from 'react'
import { Link, Navigate, useLocation, useNavigate } from 'react-router-dom'
import {
  ArrowLeft,
  Bell,
  ClipboardCheck,
  MessageCircle,
  Paperclip,
  ShieldAlert,
  X,
} from 'lucide-react'
import { useAccount } from '@/auth'
import { formatLkr } from '@/data'
import { notify } from '@/lib/notify'
import { supabase } from '@/lib/supabase'
import { getAdminTransactions } from '@/services/admin'
import {
  getMyEnquiries,
  getMyTransactions,
  getNotifications,
  markAllNotificationsRead,
  markNotificationRead,
  updateEnquiryStatus,
} from '@/services/dashboard'
import {
  blockConversation,
  broadcastTyping,
  createConversation,
  getAttachmentUrl,
  getCurrentUserId,
  getMessages,
  getMyAiSettings,
  getUnreadCount,
  handoverConversation,
  listConversations,
  markMessagesRead,
  reportConversation,
  sendMessage,
  subscribeToConversation,
  subscribeToTyping,
  updateAiSettings,
  updatePresence,
  type Conversation,
  type Message,
} from '@/services/messaging'
import { ReasonDialog } from '@/components/ReasonDialog'
import {
  DashboardEmpty,
  RowsSkeleton,
  StatusBadge,
} from '@/components/dashboard/DashboardPrimitives'
import { PageHeading } from '@/components/dashboard/DashboardShell'
import { Alert, AlertDescription } from '@/components/ui/alert'
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog'
import { Avatar, AvatarFallback } from '@/components/ui/avatar'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { ScrollArea, ScrollBar } from '@/components/ui/scroll-area'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { Switch } from '@/components/ui/switch'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'

export function Notifications({
  embedded = false,
  refreshSignal = 0,
}: {
  embedded?: boolean
  refreshSignal?: number
} = {}) {
  const [rows, setRows] = useState<Record<string, unknown>[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')

  useEffect(() => {
    let active = true
    getNotifications()
      .then(data => {
        if (active) setRows((data || []) as Record<string, unknown>[])
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Notifications could not be loaded.')
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [refreshSignal])

  const markRead = async (id: string) => {
    try {
      await markNotificationRead(id)
      setRows(previous =>
        previous.map(row => (row.id === id ? { ...row, is_read: true } : row)),
      )
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Notification could not be updated.')
    }
  }

  const markAll = async () => {
    try {
      await markAllNotificationsRead()
      setRows(previous => previous.map(row => ({ ...row, is_read: true })))
      notify('All notifications marked as read', undefined, 'success')
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Notifications could not be updated.')
    }
  }

  return (
    <>
      {!embedded ? (
        <PageHeading
          eyebrow="Notifications"
          title="What needs your attention."
          action={
            rows.some(r => !r.is_read) ? (
              <Button variant="outline" className="bg-card" onClick={markAll}>
                Mark all as read
              </Button>
            ) : undefined
          }
        />
      ) : (
        rows.some(r => !r.is_read) && (
          <div className="mb-4 flex justify-end">
            <Button variant="outline" size="sm" className="bg-card" onClick={markAll}>
              Mark all as read
            </Button>
          </div>
        )
      )}
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      <Card className="overflow-hidden border-border/70 py-0 shadow-xs">
        {loading ? (
          <RowsSkeleton count={4} />
        ) : rows.length ? (
          <div className="divide-y divide-border/70">
            {rows.map(row => (
              <button
                type="button"
                key={String(row.id)}
                onClick={() => void markRead(String(row.id))}
                className={`flex w-full items-start gap-3.5 px-5 py-4 text-left transition-colors hover:bg-[#eef1df] ${
                  row.is_read ? '' : 'bg-[#eef1df]/75'
                }`}
              >
                <span className="grid size-8 shrink-0 place-items-center rounded-md bg-[#e4eed0] text-[#214535]">
                  <Bell className="size-4" />
                </span>
                <span className="min-w-0 flex-1 space-y-1">
                  <span className="flex items-center gap-2">
                    <b className="text-sm font-semibold text-foreground">{String(row.title)}</b>
                    {!row.is_read && <Badge className="bg-[#214535] text-[10px]">New</Badge>}
                  </span>
                  <p className="text-xs text-muted-foreground">{String(row.message)}</p>
                  <small className="block text-[11px] text-muted-foreground">
                    {new Date(String(row.created_at)).toLocaleString('en-LK')}
                  </small>
                </span>
              </button>
            ))}
          </div>
        ) : (
          <DashboardEmpty
            icon={Bell}
            className="border-0"
            title="No notifications"
            description="New messages, listing updates, and transaction changes will appear here."
          />
        )}
      </Card>
    </>
  )
}

function Attachment({ path, name }: { path: string; name: string }) {
  const [url, setUrl] = useState('')
  useEffect(() => {
    let active = true
    getAttachmentUrl(path)
      .then(value => {
        if (active) setUrl(value || '')
      })
      .catch(() => undefined)
    return () => {
      active = false
    }
  }, [path])
  return url ? (
    <a className="message-attachment" href={url} target="_blank" rel="noreferrer">
      <img src={url} alt={name} />
    </a>
  ) : (
    <small>Attachment unavailable</small>
  )
}

export function Enquiries() {
  const location = useLocation()
  const navigate = useNavigate()
  const [conversations, setConversations] = useState<Conversation[]>([])
  const [selectedId, setSelectedId] = useState('')
  const [mobileShowThread, setMobileShowThread] = useState(false)
  const [messages, setMessages] = useState<Message[]>([])
  const [draft, setDraft] = useState('')
  const [attachment, setAttachment] = useState<File>()
  const [error, setError] = useState('')
  const [sending, setSending] = useState(false)
  const [currentUserId, setCurrentUserId] = useState<string | null>(null)
  const [aiEnabled, setAiEnabled] = useState(false)
  const [autoReply, setAutoReply] = useState(false)
  const [aiTimeout, setAiTimeout] = useState(300)
  const [savingSettings, setSavingSettings] = useState(false)
  const [unread, setUnread] = useState<Record<string, number>>({})
  const [typingUser, setTypingUser] = useState('')
  const [reportOpen, setReportOpen] = useState(false)
  const [blockConfirmOpen, setBlockConfirmOpen] = useState(false)
  const [actionBusy, setActionBusy] = useState(false)

  const channelRef = useRef<ReturnType<typeof subscribeToConversation>>(null)
  const streamRef = useRef<HTMLDivElement>(null)
  const selected = conversations.find(conversation => conversation.id === selectedId)

  useEffect(() => {
    let active = true
    Promise.all([listConversations(), getCurrentUserId(), getMyAiSettings()])
      .then(async ([rows, userId, aiSettings]) => {
        if (!active) return
        setConversations(rows)
        setCurrentUserId(userId)
        setAiEnabled(aiSettings.ai_assistant_enabled)
        setAutoReply(aiSettings.ai_auto_reply_enabled)
        setAiTimeout(aiSettings.ai_reply_timeout_seconds)

        if (userId) {
          Promise.all(
            rows.map(async row => [row.id, await getUnreadCount(row.id, userId)] as const),
          )
            .then(counts => {
              if (active) setUnread(Object.fromEntries(counts))
            })
            .catch(() => undefined)
        }

        const listingId = new URLSearchParams(location.search).get('listing')
        if (listingId) {
          try {
            const id = await createConversation(listingId)
            const refreshed = await listConversations()
            if (!active) return
            setConversations(refreshed)
            setSelectedId(id)
            setMobileShowThread(true)
            navigate('/dashboard/messages', { replace: true })
          } catch (reason) {
            if (active) {
              setError(
                reason instanceof Error ? reason.message : 'Conversation could not be started.',
              )
            }
          }
        } else if (rows[0]) {
          setSelectedId(rows[0].id)
        }
        updatePresence('online').catch(() => undefined)
      })
      .catch(reason => {
        if (active) {
          setError(
            reason instanceof Error ? reason.message : 'Conversations could not be loaded.',
          )
        }
      })

    return () => {
      active = false
      updatePresence('offline').catch(() => undefined)
    }
  }, [location.search, navigate])

  useEffect(() => {
    if (!selectedId) return
    let active = true
    getMessages(selectedId)
      .then(rows => {
        if (!active) return
        setMessages(rows)
        if (currentUserId) {
          const unreadIds = rows
            .filter(m => m.sender_id !== currentUserId)
            .map(m => m.id)
          if (unreadIds.length) {
            markMessagesRead(unreadIds)
              .then(() => {
                if (active) setUnread(prev => ({ ...prev, [selectedId]: 0 }))
              })
              .catch(() => undefined)
          }
        }
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Messages could not be loaded.')
        }
      })

    const channel = subscribeToConversation(selectedId, incoming => {
      setMessages(previous =>
        previous.some(message => message.id === incoming.id) ? previous : [...previous, incoming],
      )
      if (incoming.sender_id !== currentUserId) {
        markMessagesRead([incoming.id]).catch(() => undefined)
      }
    })
    channelRef.current = channel
    if (channel) {
      subscribeToTyping(channel, (userId, isTyping) => {
        if (userId !== currentUserId) {
          setTypingUser(isTyping ? 'The other participant is typing...' : '')
        }
      })
    }

    return () => {
      active = false
      channelRef.current = null
      if (channel) void channel.unsubscribe()
    }
  }, [selectedId, currentUserId])

  useEffect(() => {
    if (streamRef.current) {
      streamRef.current.scrollTop = streamRef.current.scrollHeight
    }
  }, [messages.length, selectedId])

  const send = async (event: FormEvent) => {
    event.preventDefault()
    if (!selectedId || (!draft.trim() && !attachment)) return
    setSending(true)
    setError('')
    try {
      const message = await sendMessage(selectedId, draft, attachment)
      setMessages(previous =>
        previous.some(item => item.id === message.id) ? previous : [...previous, message],
      )
      setDraft('')
      setAttachment(undefined)
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Message could not be sent.')
    } finally {
      setSending(false)
    }
  }

  const saveAiSettings = async () => {
    setSavingSettings(true)
    setError('')
    try {
      await updateAiSettings({
        ai_assistant_enabled: aiEnabled,
        ai_auto_reply_enabled: autoReply,
        ai_reply_timeout_seconds: aiTimeout,
      })
      notify('Reply settings saved', 'Your availability preferences were updated.', 'success')
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'AI settings could not be saved.')
    } finally {
      setSavingSettings(false)
    }
  }

  const handleReportSubmit = async (reason: string) => {
    if (!selected) return
    setActionBusy(true)
    try {
      await reportConversation(selected.id, reason)
      setReportOpen(false)
      notify('Conversation reported', 'Moderators will review this thread.', 'success')
    } catch (issue) {
      setError(issue instanceof Error ? issue.message : 'Report could not be sent.')
    } finally {
      setActionBusy(false)
    }
  }

  const handleBlockConfirm = async () => {
    if (!selected) return
    setActionBusy(true)
    try {
      await blockConversation(selected.id)
      setConversations(prev =>
        prev.map(item =>
          item.id === selected.id
            ? { ...item, blocked_at: new Date().toISOString(), blocked_by: currentUserId }
            : item,
        ),
      )
      setBlockConfirmOpen(false)
      notify('Conversation blocked', 'No further messages can be sent here.', 'default')
    } catch (issue) {
      setError(issue instanceof Error ? issue.message : 'Conversation could not be blocked.')
    } finally {
      setActionBusy(false)
    }
  }

  const isBlocked = Boolean(selected?.blocked_at)

  const partnerName = (conversation: Conversation) => {
    const other = conversation.conversation_participants.find(
      participant => participant.user_id !== currentUserId,
    )
    if (other?.profiles?.full_name) return other.profiles.full_name
    const isSeller =
      conversation.cow_listings?.seller_id &&
      other?.user_id === conversation.cow_listings.seller_id
    return isSeller ? 'Cattle Seller' : 'Interested Buyer'
  }

  return (
    <>
      <PageHeading eyebrow="Conversations" title="Keep the conversation inside Pasu." />
      <ReasonDialog
        open={reportOpen}
        title="Report this conversation?"
        description="Describe what happened so a Pasu moderator can review it."
        confirmLabel="Submit report"
        placeholder="Describe inappropriate behaviour, spam, or off-platform pressure..."
        busy={actionBusy}
        onCancel={() => setReportOpen(false)}
        onConfirm={handleReportSubmit}
      />

      <AlertDialog open={blockConfirmOpen} onOpenChange={setBlockConfirmOpen}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Block this conversation?</AlertDialogTitle>
            <AlertDialogDescription>
              Blocking stops new messages in this conversation for both participants.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel disabled={actionBusy}>Cancel</AlertDialogCancel>
            <AlertDialogAction
              variant="destructive"
              disabled={actionBusy}
              onClick={event => {
                event.preventDefault()
                void handleBlockConfirm()
              }}
            >
              {actionBusy ? 'Blocking…' : 'Block conversation'}
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>

      <div className={`messaging-layout ${mobileShowThread ? 'mobile-thread-open' : ''}`}>
        <Card className="conversation-list overflow-hidden border-border/70 py-0 shadow-xs">
          <CardHeader className="flex flex-row items-center justify-between border-b border-border/70 p-4">
            <div>
              <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
                Your inbox
              </CardDescription>
              <CardTitle className="text-base">{conversations.length} conversations</CardTitle>
            </div>
            <MessageCircle className="size-5 text-[#c86d4d]" />
          </CardHeader>
          <ScrollArea className="max-h-[500px]">
            {conversations.length ? (
              conversations.map(conversation => {
                const other = conversation.conversation_participants.find(
                  participant => participant.user_id !== currentUserId,
                )
                const displayName = partnerName(conversation)
                return (
                  <button
                    type="button"
                    className={`conversation-row ${conversation.id === selectedId ? 'active' : ''}`}
                    key={conversation.id}
                    onClick={() => {
                      setSelectedId(conversation.id)
                      setMobileShowThread(true)
                      setTypingUser('')
                    }}
                  >
                    <Avatar>
                      <AvatarFallback className="bg-[#edeade] font-bold text-[#214535]">
                        {displayName.slice(0, 1).toUpperCase()}
                      </AvatarFallback>
                    </Avatar>
                    <span className="min-w-0 flex-1">
                      <b className="block truncate text-sm">{displayName}</b>
                      <small className="block truncate">
                        {conversation.cow_listings?.title || 'Cattle listing'}
                      </small>
                      <em className="block truncate">
                        {conversation.blocked_at
                          ? 'Blocked'
                          : other?.profiles?.availability_status === 'online'
                            ? 'Online'
                            : 'Private thread'}
                        {unread[conversation.id] ? ` · ${unread[conversation.id]} unread` : ''}
                      </em>
                    </span>
                  </button>
                )
              })
            ) : (
              <p className="p-5 text-xs text-muted-foreground">
                Start from an approved cattle listing to open your first private conversation.
              </p>
            )}
          </ScrollArea>
        </Card>

        <Card className="chat-panel overflow-hidden border-border/70 py-0 shadow-xs">
          {selected ? (
            <>
              <div className="chat-header">
                <div>
                  <button
                    type="button"
                    className="mobile-inbox-back"
                    onClick={() => setMobileShowThread(false)}
                  >
                    <ArrowLeft size={15} /> All conversations
                  </button>
                  <p className="panel-kicker">Listing conversation</p>
                  <h2 className="font-semibold">{selected.cow_listings?.title || 'Cattle listing'}</h2>
                  <small>
                    {selected.cow_listings
                      ? `${formatLkr(selected.cow_listings.asking_price_lkr)} · `
                      : ''}
                    Private between participants
                  </small>
                </div>
                <div className="chat-actions">
                  <StatusBadge
                    status={isBlocked ? 'blocked' : 'approved'}
                    label={isBlocked ? 'Blocked' : 'Protected'}
                  />
                  <Button
                    type="button"
                    variant="ghost"
                    size="icon-sm"
                    title="Report conversation"
                    aria-label="Report conversation"
                    onClick={() => setReportOpen(true)}
                  >
                    <ShieldAlert className="size-4" />
                  </Button>
                  {!isBlocked && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon-sm"
                      title="Block conversation"
                      aria-label="Block conversation"
                      onClick={() => setBlockConfirmOpen(true)}
                    >
                      <X className="size-4" />
                    </Button>
                  )}
                </div>
              </div>

              <div className="message-stream" ref={streamRef}>
                {messages.length ? (
                  messages.map(message => (
                    <div
                      key={message.id}
                      className={`message-bubble rounded-lg ${
                        message.sender_type === 'ai'
                          ? 'ai'
                          : message.sender_id === currentUserId
                            ? 'mine'
                            : ''
                      }`}
                    >
                      <p>{message.body}</p>
                      {message.attachment_path && (
                        <Attachment
                          path={message.attachment_path}
                          name={message.attachment_name || 'Attached image'}
                        />
                      )}
                      <small>
                        {message.sender_type === 'ai' ? 'Automated AI response · ' : ''}
                        {new Date(message.sent_at).toLocaleString('en-LK')}
                      </small>
                    </div>
                  ))
                ) : (
                  <DashboardEmpty
                    icon={MessageCircle}
                    className="border-0 bg-transparent"
                    title="Start with a useful question"
                    description="Ask about inspection, feeding, availability, or the listing details."
                  />
                )}
                {typingUser && <small className="typing-indicator">{typingUser}</small>}
              </div>

              {isBlocked ? (
                <div className="chat-blocked-bar">
                  This conversation has been blocked. No new messages can be sent.
                </div>
              ) : (
                <>
                  {attachment && (
                    <div className="chat-attachment-bar">
                      <span>
                        <Paperclip size={13} /> {attachment.name}
                      </span>
                      <button
                        type="button"
                        onClick={() => setAttachment(undefined)}
                        aria-label="Remove attachment"
                      >
                        <X size={13} />
                      </button>
                    </div>
                  )}
                  <form className="flex items-center gap-2 border-t border-border p-3" onSubmit={send}>
                    <label className="attachment-button rounded-md" aria-label="Attach image">
                      <input
                        type="file"
                        accept="image/*"
                        onChange={event => {
                          const file = event.target.files?.[0]
                          if (file && (!file.type.startsWith('image/') || file.size > 5 * 1024 * 1024)) {
                            setError('Please attach an image under 5 MB.')
                            return
                          }
                          setError('')
                          setAttachment(file)
                          event.target.value = ''
                        }}
                      />
                      <span>+</span>
                    </label>
                    <Input
                      value={draft}
                      onChange={event => {
                        setDraft(event.target.value)
                        if (channelRef.current && currentUserId) {
                          broadcastTyping(
                            channelRef.current,
                            currentUserId,
                            Boolean(event.target.value),
                          ).catch(() => undefined)
                        }
                      }}
                      placeholder="Write a message..."
                      className="flex-1 bg-card"
                    />
                    <Button type="submit" disabled={sending}>
                      {sending ? 'Sending...' : 'Send'}
                    </Button>
                  </form>
                  {supabase && (
                    <button
                      type="button"
                      className="handover-link"
                      onClick={() =>
                        handoverConversation(selected.id)
                          .then(() => {
                            setAiEnabled(false)
                            setAutoReply(false)
                            notify(
                              'Manual takeover active',
                              'Automated replies are disabled for this thread.',
                              'success',
                            )
                          })
                          .catch(reason =>
                            setError(
                              reason instanceof Error
                                ? reason.message
                                : 'AI handover could not be stopped.',
                            ),
                          )
                      }
                    >
                      Take over this conversation manually
                    </button>
                  )}
                </>
              )}
            </>
          ) : (
            <DashboardEmpty
              icon={MessageCircle}
              className="border-0"
              title="Your conversations will appear here"
              description="Choose an approved listing to start a private conversation."
            />
          )}
        </Card>
      </div>

      <Card className="mt-5 border-border/70 shadow-xs">
        <CardContent className="flex flex-col justify-between gap-6 p-5 md:flex-row md:items-center">
          <div className="space-y-1.5">
            <p className="panel-kicker">Availability &amp; automatic replies</p>
            <h2 className="text-xl font-medium">Let Pasu help while you are away.</h2>
            <p className="max-w-xl text-xs leading-relaxed text-muted-foreground">
              AI replies only use verified listing information, identify themselves, and never
              negotiate or confirm a transaction.
            </p>
          </div>
          <div className="flex min-w-[260px] flex-col gap-3.5">
            <div className="flex items-center justify-between gap-4">
              <Label htmlFor="ai-enabled" className="text-xs font-medium">
                Enable AI assistant
              </Label>
              <Switch
                id="ai-enabled"
                checked={aiEnabled}
                onCheckedChange={setAiEnabled}
              />
            </div>
            <div className="flex items-center justify-between gap-4">
              <Label htmlFor="ai-autoreply" className="text-xs font-medium">
                Reply after I am unavailable
              </Label>
              <Switch
                id="ai-autoreply"
                checked={autoReply}
                disabled={!aiEnabled}
                onCheckedChange={setAutoReply}
              />
            </div>
            <div className="flex items-center justify-between gap-4">
              <Label htmlFor="ai-delay" className="text-xs font-medium">
                Delay
              </Label>
              <Select
                value={String(aiTimeout)}
                disabled={!aiEnabled || !autoReply}
                onValueChange={val => setAiTimeout(Number(val))}
              >
                <SelectTrigger id="ai-delay" className="h-8 w-36 bg-card">
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="60">1 minute</SelectItem>
                  <SelectItem value="300">5 minutes</SelectItem>
                  <SelectItem value="900">15 minutes</SelectItem>
                  <SelectItem value="3600">1 hour</SelectItem>
                </SelectContent>
              </Select>
            </div>
            <Button
              type="button"
              variant="outline"
              className="w-full bg-card"
              onClick={saveAiSettings}
              disabled={savingSettings}
            >
              {savingSettings ? 'Saving...' : 'Save reply settings'}
            </Button>
          </div>
        </CardContent>
      </Card>
      {error && (
        <Alert variant="destructive" className="mt-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
    </>
  )
}

export function Transactions({
  embedded = false,
  refreshSignal = 0,
}: {
  embedded?: boolean
  refreshSignal?: number
} = {}) {
  const [rows, setRows] = useState<Record<string, unknown>[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const admin = useAccount()?.role === 'admin'

  useEffect(() => {
    let active = true
    ;(admin ? getAdminTransactions() : getMyTransactions())
      .then(data => {
        if (active) setRows((data || []) as Record<string, unknown>[])
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Transactions could not be loaded.')
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [admin, refreshSignal])

  return (
    <>
      {!embedded && (
        <PageHeading
          eyebrow={admin ? 'Owner workspace' : 'Your records'}
          title={admin ? 'Monitor every transaction.' : 'Every step, in one place.'}
        />
      )}
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      <Card className="overflow-hidden border-border/70 py-0 shadow-xs">
        {loading ? (
          <RowsSkeleton count={4} />
        ) : rows.length ? (
          <ScrollArea className="w-full">
            <Table className="min-w-[720px]">
              <TableHeader className="bg-[#faf9f5]">
                <TableRow className="hover:bg-[#faf9f5]">
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Listing
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    {admin ? 'Parties' : 'Role'}
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Offered / agreed
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Status
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Payment
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Updated
                  </TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {rows.map(row => (
                  <TableRow key={String(row.id)}>
                    <TableCell className="px-4 py-3.5">
                      <b className="block font-semibold text-foreground">
                        {String(
                          (row.cow_listings as { title?: string } | null)?.title ||
                            'Cattle transaction',
                        )}
                      </b>
                      <small className="text-[11px] text-muted-foreground">
                        Asking {formatLkr(Number(row.asking_price_lkr))}
                      </small>
                    </TableCell>
                    <TableCell className="px-4 text-xs">
                      {admin
                        ? `${String((row.buyer as { full_name?: string } | null)?.full_name || 'Buyer')} / ${String((row.seller as { full_name?: string } | null)?.full_name || 'Seller')}`
                        : String(row.viewer_role || 'Participant')}
                    </TableCell>
                    <TableCell className="px-4 text-xs tabular-nums">
                      {row.agreed_price_lkr
                        ? formatLkr(Number(row.agreed_price_lkr))
                        : 'Not agreed'}
                    </TableCell>
                    <TableCell className="px-4">
                      <StatusBadge status={String(row.transaction_status)} />
                    </TableCell>
                    <TableCell className="px-4 text-xs capitalize">
                      {String(row.payment_status)}
                    </TableCell>
                    <TableCell className="px-4 text-xs text-muted-foreground tabular-nums">
                      {new Date(String(row.updated_at)).toLocaleDateString('en-LK')}
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
            <ScrollBar orientation="horizontal" />
          </ScrollArea>
        ) : (
          <DashboardEmpty
            icon={ClipboardCheck}
            className="border-0"
            title="No transactions yet"
            description="Submit an offer on a cattle listing to start tracking your deal here."
          />
        )}
      </Card>
    </>
  )
}

export function EnquiriesList() {
  const location = useLocation()
  const listingParam = new URLSearchParams(location.search).get('listing')
  const [rows, setRows] = useState<Record<string, unknown>[]>([])
  const [loading, setLoading] = useState(!listingParam)
  const [error, setError] = useState('')

  useEffect(() => {
    if (listingParam) return
    getMyEnquiries()
      .then(data => setRows((data || []) as Record<string, unknown>[]))
      .catch(reason =>
        setError(reason instanceof Error ? reason.message : 'Enquiries could not be loaded.'),
      )
      .finally(() => setLoading(false))
  }, [listingParam])

  if (listingParam) {
    return <Navigate to={`/dashboard/messages?listing=${encodeURIComponent(listingParam)}`} replace />
  }

  const changeStatus = async (id: string, status: 'replied' | 'closed') => {
    try {
      await updateEnquiryStatus(id, status)
      setRows(prev =>
        prev.map(row => (row.id === id ? { ...row, enquiry_status: status } : row)),
      )
      notify('Enquiry updated', `Marked as ${status}.`, 'success')
    } catch (issue) {
      setError(issue instanceof Error ? issue.message : 'Enquiry could not be updated.')
    }
  }

  return (
    <>
      <PageHeading
        eyebrow="Enquiries"
        title="Questions with a clear next step."
        action={
          <Button asChild>
            <Link to="/dashboard/messages">
              <MessageCircle className="size-4" /> Open messages
            </Link>
          </Button>
        }
      />
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      <Card className="overflow-hidden border-border/70 py-0 shadow-xs">
        {loading ? (
          <RowsSkeleton count={4} />
        ) : rows.length ? (
          <div className="divide-y divide-border/70">
            {rows.map(row => {
              const listing = row.cow_listings as { title?: string; asking_price_lkr?: number } | null
              const buyer = row.buyer as { full_name?: string } | null
              const seller = row.seller as { full_name?: string } | null
              const partnerName =
                buyer?.full_name || seller?.full_name || String(row.viewer_role || 'Marketplace user')
              return (
                <div className="flex flex-wrap items-center gap-3.5 px-5 py-4" key={String(row.id)}>
                  <Avatar>
                    <AvatarFallback className="bg-[#edeade] font-bold text-[#214535]">
                      {partnerName.slice(0, 1).toUpperCase()}
                    </AvatarFallback>
                  </Avatar>
                  <div className="min-w-0 flex-1 space-y-1">
                    <b className="block text-sm font-semibold">
                      {String(listing?.title || 'Cattle enquiry')}
                    </b>
                    <p className="text-xs text-muted-foreground">{String(row.message)}</p>
                    <small className="block text-[11px] text-muted-foreground">
                      {String(row.viewer_role || 'Enquiry')} ·{' '}
                      {new Date(String(row.created_at)).toLocaleString('en-LK')} · {partnerName}
                    </small>
                  </div>
                  <StatusBadge status={String(row.enquiry_status)} />
                  {row.enquiry_status === 'open' && row.viewer_role === 'Received' && (
                    <Button
                      variant="outline"
                      size="xs"
                      onClick={() => void changeStatus(String(row.id), 'replied')}
                    >
                      Mark replied
                    </Button>
                  )}
                  <Button variant="ghost" size="icon-sm" asChild title="Open private chat">
                    <Link
                      to={`/dashboard/messages?listing=${encodeURIComponent(String(row.cow_listing_id))}`}
                      aria-label="Open messages"
                    >
                      <MessageCircle className="size-4" />
                    </Link>
                  </Button>
                </div>
              )
            })}
          </div>
        ) : (
          <DashboardEmpty
            icon={MessageCircle}
            className="border-0"
            title="No enquiries yet"
            description="Questions you send or receive about cattle will appear here."
            action={
              <Button asChild>
                <Link to="/dashboard/browse">Browse cattle</Link>
              </Button>
            }
          />
        )}
      </Card>
    </>
  )
}
