import { useState } from 'react'
import { Button } from './ui/button'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from './ui/dialog'
import { Label } from './ui/label'
import { Textarea } from './ui/textarea'

type ReasonDialogProps = {
  open: boolean
  title: string
  description: string
  confirmLabel: string
  placeholder?: string
  busy?: boolean
  onCancel: () => void
  onConfirm: (reason: string) => void
}

function ReasonDialogBody({
  title,
  description,
  confirmLabel,
  placeholder,
  busy = false,
  onCancel,
  onConfirm,
}: Omit<ReasonDialogProps, 'open'>) {
  const [reason, setReason] = useState('')

  return (
    <DialogContent>
      <DialogHeader>
        <DialogTitle>{title}</DialogTitle>
        <DialogDescription>{description}</DialogDescription>
      </DialogHeader>
      <div className="grid gap-2 py-1">
        <Label htmlFor="moderation-reason" className="text-xs text-muted-foreground">
          Reason
        </Label>
        <Textarea
          id="moderation-reason"
          value={reason}
          onChange={event => setReason(event.target.value)}
          placeholder={placeholder || 'Write the reason that will be shown to the account owner.'}
          rows={4}
        />
      </div>
      <DialogFooter>
        <Button type="button" variant="outline" onClick={onCancel} disabled={busy}>
          Cancel
        </Button>
        <Button
          type="button"
          onClick={() => onConfirm(reason.trim())}
          disabled={busy || reason.trim().length < 2}
        >
          {busy ? 'Saving...' : confirmLabel}
        </Button>
      </DialogFooter>
    </DialogContent>
  )
}

/**
 * A moderation decision always needs a reason the other person can read, so the
 * prompt lives in a real dialog instead of a blocking browser prompt.
 */
export function ReasonDialog({ open, ...props }: ReasonDialogProps) {
  return (
    <Dialog
      open={open}
      onOpenChange={next => {
        if (!next) props.onCancel()
      }}
    >
      {open ? <ReasonDialogBody {...props} /> : null}
    </Dialog>
  )
}
