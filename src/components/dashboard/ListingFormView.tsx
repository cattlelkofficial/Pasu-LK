import { useEffect, useState, type FormEvent } from 'react'
import { Link } from 'react-router-dom'
import { ArrowUpRight, Check, CircleUserRound, ImagePlus, ShieldAlert, X } from 'lucide-react'
import { isProfileComplete, useAccount } from '@/auth'
import { commonBreeds, districts } from '@/data'
import { notify } from '@/lib/notify'
import { createListing, getEditableListing, updateListing } from '@/services/marketplace'
import { SearchableDropdown } from '@/components/FormControls'
import { PageHeading } from '@/components/dashboard/DashboardShell'
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { Skeleton } from '@/components/ui/skeleton'
import { Textarea } from '@/components/ui/textarea'

export function AddOrEditListing({ editId }: { editId?: string }) {
  const edit = Boolean(editId)
  const id = editId
  const account = useAccount()
  const [loadingInitial, setLoadingInitial] = useState(edit)
  const [submittedMode, setSubmittedMode] = useState<'draft' | 'pending' | null>(null)
  const [formError, setFormError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  const [title, setTitle] = useState('')
  const [breedChoice, setBreedChoice] = useState('Jersey Cross')
  const [customBreed, setCustomBreed] = useState('')
  const [gender, setGender] = useState<'Female' | 'Male'>('Female')
  const [ageYears, setAgeYears] = useState('4')
  const [price, setPrice] = useState('')
  const [district, setDistrict] = useState(account?.district || 'Kandy')
  const [city, setCity] = useState(account?.city || '')
  const [description, setDescription] = useState('')
  const [dailyYield, setDailyYield] = useState('')
  const [morningYield, setMorningYield] = useState('')
  const [eveningYield, setEveningYield] = useState('')
  const [health, setHealth] = useState('Excellent')
  const [vaccination, setVaccination] = useState('Up to date')
  const [pregnancy, setPregnancy] = useState('Not applicable')
  const [rejectionReason, setRejectionReason] = useState<string | null>(null)

  const [existingImages, setExistingImages] = useState<
    { id: string; image_url: string; is_primary: boolean; display_order: number }[]
  >([])
  const [removedImageIds, setRemovedImageIds] = useState<string[]>([])
  const [newPhotos, setNewPhotos] = useState<{ file: File; preview: string }[]>([])

  useEffect(() => {
    if (!edit || !id) return
    let active = true
    getEditableListing(id)
      .then(data => {
        if (!active) return
        if (!data) {
          setFormError('This listing could not be found or cannot be edited.')
          return
        }
        setTitle(data.title)
        if (commonBreeds.includes(data.breed) && data.breed !== 'Other') {
          setBreedChoice(data.breed)
        } else {
          setBreedChoice('Other')
          setCustomBreed(data.breed)
        }
        setGender(data.gender)
        setAgeYears(String(Number((data.ageMonths / 12).toFixed(1))))
        setPrice(String(data.price))
        setDistrict(data.district)
        setCity(data.city)
        setDescription(data.description)
        setDailyYield(String(data.dailyYield))
        setMorningYield(data.morningYield ? String(data.morningYield) : '')
        setEveningYield(data.eveningYield ? String(data.eveningYield) : '')
        setHealth(data.health)
        setVaccination(data.vaccination)
        setPregnancy(data.pregnancy)
        setRejectionReason(data.rejectionReason)
        setExistingImages(data.images)
      })
      .catch(reason => {
        if (active) {
          setFormError(reason instanceof Error ? reason.message : 'Listing could not be loaded.')
        }
      })
      .finally(() => {
        if (active) setLoadingInitial(false)
      })
    return () => {
      active = false
    }
  }, [edit, id])

  useEffect(() => {
    return () => {
      newPhotos.forEach(item => URL.revokeObjectURL(item.preview))
    }
  }, [newPhotos])

  if (account?.role !== 'admin' && !isProfileComplete(account)) {
    return (
      <Card className="mx-auto my-5 max-w-xl py-12 text-center shadow-xs">
        <CardContent className="flex flex-col items-center space-y-4">
          <span className="grid size-13 place-items-center rounded-full bg-[#c8df71] text-[#214535]">
            <CircleUserRound className="size-6" />
          </span>
          <p className="eyebrow m-0">One more step</p>
          <h1 className="text-4xl leading-none font-medium tracking-[-0.05em]">
            Complete your profile <br />
            <em>before listing.</em>
          </h1>
          <p className="max-w-sm text-sm leading-relaxed text-muted-foreground">
            Buyers need a little context. Add your full name, email, phone, district and city before
            submitting cattle.
          </p>
          <Button asChild>
            <Link to="/dashboard/profile">
              Complete profile <ArrowUpRight className="size-4" />
            </Link>
          </Button>
        </CardContent>
      </Card>
    )
  }

  if (loadingInitial) {
    return (
      <Card className="space-y-4 p-6">
        <Skeleton className="h-6 w-56" />
        <Skeleton className="h-10 w-full" />
        <Skeleton className="h-10 w-full" />
        <Skeleton className="h-28 w-full" />
      </Card>
    )
  }

  if (submittedMode) {
    return (
      <Card className="mx-auto my-4 max-w-2xl py-14 text-center shadow-xs">
        <CardContent className="flex flex-col items-center space-y-4">
          <span className="grid size-14 place-items-center rounded-full bg-[#c8df71] text-[#214535]">
            <Check className="size-6" />
          </span>
          <p className="eyebrow m-0">{submittedMode === 'draft' ? 'Saved' : 'On its way'}</p>
          <h1 className="text-4xl leading-none font-medium tracking-[-0.05em]">
            {submittedMode === 'draft' ? (
              <>
                Your draft is saved <br />
                <em>for later.</em>
              </>
            ) : (
              <>
                Your listing is ready <br />
                <em>for review.</em>
              </>
            )}
          </h1>
          <p className="max-w-sm text-sm leading-relaxed text-muted-foreground">
            {submittedMode === 'draft'
              ? 'You can finish editing and submit it for administrator approval anytime from My listings.'
              : 'Our team will check the details and approve your listing shortly.'}
          </p>
          <Button asChild>
            <Link to="/dashboard/listings">View my listings</Link>
          </Button>
        </CardContent>
      </Card>
    )
  }

  const keptImages = existingImages.filter(img => !removedImageIds.includes(img.id))
  const totalPhotos = keptImages.length + newPhotos.length

  const handlePhotoSelect = (files: FileList | null) => {
    if (!files) return
    setFormError('')
    const selected = Array.from(files).filter(file => file.size > 0)
    const remaining = Math.max(0, 6 - totalPhotos)
    if (selected.length > remaining) {
      setFormError(`You can attach up to 6 photos per listing (${remaining} slots remaining).`)
    }
    const valid = selected.slice(0, remaining).filter(file => {
      if (!file.type.startsWith('image/')) {
        setFormError(`"${file.name}" is not a supported image file.`)
        return false
      }
      if (file.size > 10 * 1024 * 1024) {
        setFormError(`"${file.name}" is larger than 10 MB.`)
        return false
      }
      return true
    })
    setNewPhotos(previous => [
      ...previous,
      ...valid.map(file => ({ file, preview: URL.createObjectURL(file) })),
    ])
  }

  const saveListing = async (mode: 'draft' | 'pending') => {
    setSubmitting(true)
    setFormError('')
    try {
      const resolvedBreed = breedChoice === 'Other' ? customBreed.trim() || 'Other' : breedChoice
      const parsedAgeMonths = Math.round(Number(ageYears || 0) * 12)
      const parsedDailyYield = Number(dailyYield || 0)
      const parsedMorning = Number(morningYield || 0)
      const parsedEvening = Number(eveningYield || 0)
      const computedDaily =
        parsedDailyYield > 0 ? parsedDailyYield : parsedMorning + parsedEvening

      const payload = {
        title,
        breed: resolvedBreed,
        gender,
        ageMonths: parsedAgeMonths,
        price: Number(price),
        dailyYield: computedDaily,
        morningYield: parsedMorning,
        eveningYield: parsedEvening,
        district,
        city,
        description,
        health,
        vaccination,
        pregnancy,
      }

      if (edit && id) {
        await updateListing(id, payload, {
          newPhotos: newPhotos.map(item => item.file),
          removedImageIds,
          keptImageCount: keptImages.length,
          targetStatus: mode,
        })
      } else {
        await createListing(
          payload,
          newPhotos.map(item => item.file),
          { asDraft: mode === 'draft' },
        )
      }
      setSubmittedMode(mode)
      notify(
        mode === 'draft' ? 'Draft saved' : 'Listing submitted',
        mode === 'draft'
          ? 'Find it anytime in My listings.'
          : 'Waiting for administrator review.',
        'success',
      )
    } catch (error) {
      setFormError(
        error instanceof Error ? error.message : 'The listing could not be submitted.',
      )
    } finally {
      setSubmitting(false)
    }
  }

  const onSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    void saveListing('pending')
  }

  return (
    <>
      <PageHeading
        eyebrow="Seller workspace"
        title={edit ? 'Edit cattle listing.' : 'Add a new cattle listing.'}
      />
      {rejectionReason && (
        <Alert variant="destructive" className="mb-5 border-l-4 border-l-[#c86d4d] bg-[#f8ece6]">
          <ShieldAlert className="size-4" />
          <AlertTitle>Reviewer feedback</AlertTitle>
          <AlertDescription>{rejectionReason}</AlertDescription>
        </Alert>
      )}
      <form className="grid gap-5" onSubmit={onSubmit}>
        <Card className="border-border/70 shadow-xs">
          <CardHeader className="flex flex-row items-start gap-3.5">
            <span className="mt-0.5 text-xs font-bold text-[#c86d4d]">01</span>
            <div>
              <CardTitle className="text-xl font-medium">Tell us about the cattle</CardTitle>
              <CardDescription>The details buyers use to find a good match.</CardDescription>
            </div>
          </CardHeader>
          <CardContent className="grid gap-4 md:grid-cols-2">
            <div className="grid gap-2">
              <Label htmlFor="listing-title">Listing title</Label>
              <Input
                id="listing-title"
                name="title"
                required
                minLength={2}
                maxLength={120}
                value={title}
                onChange={event => setTitle(event.target.value)}
                placeholder="e.g. Sudu Menike"
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-breed">Breed</Label>
              <Select value={breedChoice} onValueChange={setBreedChoice}>
                <SelectTrigger id="listing-breed" className="h-9 w-full">
                  <SelectValue placeholder="Choose breed" />
                </SelectTrigger>
                <SelectContent>
                  {commonBreeds.map(item => (
                    <SelectItem key={item} value={item}>
                      {item}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>

            {breedChoice === 'Other' && (
              <div className="grid gap-2 md:col-span-2">
                <Label htmlFor="custom-breed">Custom breed name</Label>
                <Input
                  id="custom-breed"
                  required
                  value={customBreed}
                  onChange={event => setCustomBreed(event.target.value)}
                  placeholder="Enter breed name"
                />
              </div>
            )}

            <div className="grid gap-2">
              <Label htmlFor="listing-gender">Gender</Label>
              <Select
                value={gender}
                onValueChange={val => setGender(val as 'Female' | 'Male')}
              >
                <SelectTrigger id="listing-gender" className="h-9 w-full">
                  <SelectValue placeholder="Select gender" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="Female">Female</SelectItem>
                  <SelectItem value="Male">Male</SelectItem>
                </SelectContent>
              </Select>
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-age">Age in years</Label>
              <Input
                id="listing-age"
                name="age"
                required
                type="number"
                min="0"
                max="30"
                step="0.5"
                value={ageYears}
                onChange={event => setAgeYears(event.target.value)}
                placeholder="4"
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-price">Asking price (LKR)</Label>
              <Input
                id="listing-price"
                name="price"
                required
                type="number"
                min="1"
                value={price}
                onChange={event => setPrice(event.target.value)}
                placeholder="385000"
              />
            </div>

            <div className="grid gap-1">
              <SearchableDropdown
                name="district"
                label="District"
                value={district}
                options={districts}
                onChange={setDistrict}
                required
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-city">City / area</Label>
              <Input
                id="listing-city"
                name="city"
                required
                value={city}
                onChange={event => setCity(event.target.value)}
                placeholder="Gampola"
              />
            </div>

            <div className="grid gap-2 md:col-span-2">
              <Label htmlFor="listing-description">Description</Label>
              <Textarea
                id="listing-description"
                name="description"
                required
                rows={4}
                value={description}
                onChange={event => setDescription(event.target.value)}
                placeholder="Temperament, feeding routine, calving history, and what makes this cattle a good choice."
              />
            </div>
          </CardContent>
        </Card>

        <Card className="border-border/70 shadow-xs">
          <CardHeader className="flex flex-row items-start gap-3.5">
            <span className="mt-0.5 text-xs font-bold text-[#c86d4d]">02</span>
            <div>
              <CardTitle className="text-xl font-medium">Production &amp; health</CardTitle>
              <CardDescription>Clear information builds trust.</CardDescription>
            </div>
          </CardHeader>
          <CardContent className="grid gap-4 md:grid-cols-2">
            <div className="grid gap-2">
              <Label htmlFor="listing-yield">Daily milk yield (litres)</Label>
              <Input
                id="listing-yield"
                name="yield"
                required
                type="number"
                min="0"
                step="0.1"
                value={dailyYield}
                onChange={event => setDailyYield(event.target.value)}
                placeholder="15"
              />
            </div>

            <div className="grid gap-2">
              <Label>Morning / Evening yield (optional)</Label>
              <div className="grid grid-cols-2 gap-2">
                <Input
                  type="number"
                  min="0"
                  step="0.1"
                  value={morningYield}
                  onChange={event => setMorningYield(event.target.value)}
                  placeholder="AM (L)"
                  aria-label="Morning yield litres"
                />
                <Input
                  type="number"
                  min="0"
                  step="0.1"
                  value={eveningYield}
                  onChange={event => setEveningYield(event.target.value)}
                  placeholder="PM (L)"
                  aria-label="Evening yield litres"
                />
              </div>
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-health">Health condition</Label>
              <Select value={health} onValueChange={setHealth}>
                <SelectTrigger id="listing-health" className="h-9 w-full">
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="Excellent">Excellent</SelectItem>
                  <SelectItem value="Good">Good</SelectItem>
                  <SelectItem value="Needs attention">Needs attention</SelectItem>
                </SelectContent>
              </Select>
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-vaccination">Vaccination status</Label>
              <Select value={vaccination} onValueChange={setVaccination}>
                <SelectTrigger id="listing-vaccination" className="h-9 w-full">
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="Up to date">Up to date</SelectItem>
                  <SelectItem value="Partially complete">Partially complete</SelectItem>
                  <SelectItem value="Not vaccinated">Not vaccinated</SelectItem>
                </SelectContent>
              </Select>
            </div>

            <div className="grid gap-2">
              <Label htmlFor="listing-pregnancy">Pregnancy status</Label>
              <Select value={pregnancy} onValueChange={setPregnancy}>
                <SelectTrigger id="listing-pregnancy" className="h-9 w-full">
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="Not applicable">Not applicable</SelectItem>
                  <SelectItem value="Pregnant">Pregnant</SelectItem>
                  <SelectItem value="Not pregnant">Not pregnant</SelectItem>
                </SelectContent>
              </Select>
            </div>
          </CardContent>
        </Card>

        <Card className="border-border/70 shadow-xs">
          <CardHeader className="flex flex-row items-start gap-3.5">
            <span className="mt-0.5 text-xs font-bold text-[#c86d4d]">03</span>
            <div>
              <CardTitle className="text-xl font-medium">Add photographs</CardTitle>
              <CardDescription>
                Good photos help buyers feel closer to the farm ({totalPhotos}/6 selected).
              </CardDescription>
            </div>
          </CardHeader>
          <CardContent className="space-y-4">
            <label className="upload-box rounded-lg">
              <ImagePlus size={25} />
              <b>Choose up to 6 photos</b>
              <small>JPG, PNG or WebP · up to 10 MB each · first photo is the cover</small>
              <input
                type="file"
                className="hidden-file-input"
                accept="image/jpeg,image/png,image/webp"
                multiple
                disabled={totalPhotos >= 6}
                onChange={event => {
                  handlePhotoSelect(event.target.files)
                  event.target.value = ''
                }}
              />
            </label>
            {(keptImages.length > 0 || newPhotos.length > 0) && (
              <div className="upload-preview-grid">
                {keptImages.map((img, idx) => (
                  <div className="upload-preview-item rounded-md" key={img.id}>
                    <img src={img.image_url} alt="" />
                    {idx === 0 && (
                      <Badge className="absolute bottom-1.5 left-1.5 bg-[#c8df71] text-[10px] text-[#214535]">
                        Cover
                      </Badge>
                    )}
                    <button
                      type="button"
                      aria-label="Remove existing photo"
                      onClick={() => setRemovedImageIds(prev => [...prev, img.id])}
                    >
                      <X size={13} />
                    </button>
                  </div>
                ))}
                {newPhotos.map((item, idx) => (
                  <div className="upload-preview-item rounded-md" key={item.preview}>
                    <img src={item.preview} alt={item.file.name} />
                    {keptImages.length === 0 && idx === 0 && (
                      <Badge className="absolute bottom-1.5 left-1.5 bg-[#c8df71] text-[10px] text-[#214535]">
                        Cover
                      </Badge>
                    )}
                    <button
                      type="button"
                      aria-label={`Remove ${item.file.name}`}
                      onClick={() => {
                        URL.revokeObjectURL(item.preview)
                        setNewPhotos(prev => prev.filter((_, i) => i !== idx))
                      }}
                    >
                      <X size={13} />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </CardContent>
        </Card>

        {formError && (
          <Alert variant="destructive">
            <AlertTitle>Check listing details</AlertTitle>
            <AlertDescription>{formError}</AlertDescription>
          </Alert>
        )}

        <div className="flex flex-wrap justify-end gap-2.5">
          <Button
            type="button"
            variant="outline"
            className="bg-card"
            disabled={submitting}
            onClick={() => void saveListing('draft')}
          >
            Save as draft
          </Button>
          <Button type="submit" disabled={submitting}>
            {submitting ? 'Submitting…' : 'Submit for review'} <Check className="size-4" />
          </Button>
        </div>
      </form>
    </>
  )
}
