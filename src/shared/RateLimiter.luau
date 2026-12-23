--!strict
-- Galeata cu jetoane: cate mesaje pe secunda are voie un jucator.

export type Bucket = { tokens: number, last: number }

local RateLimiter = {}

function RateLimiter.new(now: number, burst: number): Bucket
	return { tokens = burst, last = now }
end

function RateLimiter.allow(bucket: Bucket, now: number, perSecond: number, burst: number): boolean
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * perSecond)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

return RateLimiter
