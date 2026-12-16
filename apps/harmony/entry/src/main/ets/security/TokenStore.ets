export interface TokenStore {
  saveToken(token: string): Promise<void>;

  loadToken(): Promise<string | null>;

  clearToken(): Promise<void>;
}
