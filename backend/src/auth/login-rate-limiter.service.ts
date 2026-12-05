import { Injectable } from '@nestjs/common';

@Injectable()
export class LoginRateLimiterService {
  private readonly attemptsByAddress = new Map<string, number[]>();
  private readonly maximumTrackedAddresses = 10_000;

  consume(address: string, windowSeconds: number, maxRequests: number, now = Date.now()): boolean {
    const cutoff = now - windowSeconds * 1000;
    const recent = (this.attemptsByAddress.get(address) ?? []).filter(
      (timestamp) => timestamp > cutoff,
    );

    if (recent.length >= maxRequests) {
      this.attemptsByAddress.set(address, recent);
      return false;
    }

    recent.push(now);
    if (
      !this.attemptsByAddress.has(address) &&
      this.attemptsByAddress.size >= this.maximumTrackedAddresses
    ) {
      const oldestAddress = this.attemptsByAddress.keys().next().value;
      if (oldestAddress !== undefined) this.attemptsByAddress.delete(oldestAddress);
    }
    this.attemptsByAddress.set(address, recent);
    return true;
  }

  clear(): void {
    this.attemptsByAddress.clear();
  }
}
