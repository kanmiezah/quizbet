-- 1. Competition (the quiz brand)
CREATE TABLE competitions (
  id SERIAL PRIMARY KEY,
  name VARCHAR,                        -- "NSMQ", "Shark Quiz"
  description TEXT,
  logo_url VARCHAR,
  contestant_type VARCHAR,             -- 'school', 'individual', 'team'
  min_contestants INT,                 -- e.g. 2
  max_contestants INT,                 -- e.g. 3 for NSMQ
  has_draws BOOLEAN DEFAULT false,     -- can a match end in a draw?
  created_at TIMESTAMP DEFAULT NOW()
);

-- 2. Competition Config (rounds, scoring, rules)
CREATE TABLE competition_config (
  id SERIAL PRIMARY KEY,
  competition_id INT REFERENCES competitions(id),
  rounds JSONB,         -- [{ name: "Round 1", duration: 30, questions: 10 }]
  scoring_rules JSONB,  -- { correct: 1, wrong: -0.5 }
  bet_markets JSONB,    -- ["winner", "top_scorer", "round_winner"]
  max_contestants INT,
  format VARCHAR        -- 'elimination', 'league', 'group_stage'
);

-- 3. Contestants (schools, individuals, or teams)
CREATE TABLE contestants (
  id SERIAL PRIMARY KEY,
  name VARCHAR,
  type VARCHAR,          -- 'school', 'individual', 'team'
  logo_url VARCHAR,
  region VARCHAR,
  competition_id INT REFERENCES competitions(id)
);

-- 4. Season / Edition
CREATE TABLE seasons (
  id SERIAL PRIMARY KEY,
  competition_id INT REFERENCES competitions(id),
  name VARCHAR,          -- "2025 Edition", "Season 3"
  start_date DATE,
  end_date DATE,
  status VARCHAR DEFAULT 'upcoming'
);

-- 5. Event (a single match/episode)
CREATE TABLE events (
  id SERIAL PRIMARY KEY,
  competition_id INT REFERENCES competitions(id),
  season_id INT REFERENCES seasons(id),
  round_name VARCHAR,           -- "Prelims", "Semi-Final"
  contestant_ids JSONB,         -- [1, 2, 3] (references contestants)
  odds_json JSONB,
  status VARCHAR DEFAULT 'upcoming',
  locked BOOLEAN DEFAULT false,
  scheduled_at TIMESTAMP,
  result JSONB,                 -- { winner_id: 2, scores: {...} }
  created_at TIMESTAMP DEFAULT NOW()
);

-- 6. Markets (bet types per event)
CREATE TABLE markets (
  id SERIAL PRIMARY KEY,
  event_id INT REFERENCES events(id),
  name VARCHAR,           -- "Match Winner", "Round 1 Winner"
  type VARCHAR,           -- 'winner', 'round_winner', 'top_scorer'
  options JSONB,          -- [{ label: "Presec", contestant_id: 1, odds: 1.8 }]
  status VARCHAR DEFAULT 'open',
  result JSONB,           -- { winning_option: "Presec" }
  is_template BOOLEAN DEFAULT false,
  description TEXT,
  scope VARCHAR DEFAULT 'event',
  margin DECIMAL DEFAULT 10,
  odds_generation VARCHAR DEFAULT 'Auto',
  used_in_events INT DEFAULT 0,
  sub_type VARCHAR,
  config JSONB
);

-- 7. Profiles (user accounts, linked to Supabase Auth)
CREATE TABLE profiles (
  id UUID PRIMARY KEY,            -- matches auth.users.id
  email VARCHAR UNIQUE NOT NULL,
  display_name VARCHAR,
  avatar_url VARCHAR,
  balance DECIMAL DEFAULT 0,
  role VARCHAR DEFAULT 'user',    -- 'user', 'admin'
  created_at TIMESTAMP DEFAULT NOW()
);

-- 8. Bets
CREATE TABLE bets (
  id SERIAL PRIMARY KEY,
  user_id UUID REFERENCES profiles(id),
  market_id INT REFERENCES markets(id),
  selection VARCHAR,              -- the chosen option label
  selections JSONB,               -- [{ market_id, option, odds }] for parlays
  stake DECIMAL,
  potential_payout DECIMAL,
  payout DECIMAL DEFAULT 0,
  status VARCHAR DEFAULT 'pending', -- 'pending', 'won', 'lost', 'void'
  placed_at TIMESTAMP DEFAULT NOW()
);

-- 9. Transactions
CREATE TABLE transactions (
  id SERIAL PRIMARY KEY,
  user_id UUID REFERENCES profiles(id),
  type VARCHAR,            -- 'deposit', 'withdrawal', 'bet', 'payout'
  amount DECIMAL,
  reference VARCHAR,
  created_at TIMESTAMP DEFAULT NOW()
);

-- 10. Odds Snapshots (Admin Engine)
CREATE TABLE odds_snapshots (
  id SERIAL PRIMARY KEY,
  event_id INT REFERENCES events(id),
  market_id INT REFERENCES markets(id),
  generated_at TIMESTAMP DEFAULT NOW(),
  engine_version VARCHAR,
  inputs JSONB,        -- school stats used
  raw_probabilities JSONB,
  adjusted_odds JSONB, -- final odds after margin
  margin DECIMAL,
  published BOOLEAN DEFAULT false
);

-- 11. Contestant Stats (historical performance for odds engine)
CREATE TABLE contestant_stats (
  id SERIAL PRIMARY KEY,
  contestant_id INT REFERENCES contestants(id),
  season_id INT REFERENCES seasons(id),
  win_rate DECIMAL DEFAULT 0,          -- 0.0 to 1.0
  avg_score DECIMAL DEFAULT 0,
  final_appearances INT DEFAULT 0,
  trophies INT DEFAULT 0,
  h2h_win_rate DECIMAL DEFAULT 0,      -- 0.0 to 1.0
  recent_round_avg DECIMAL DEFAULT 0,
  score_std_dev DECIMAL DEFAULT 3,
  round1_avg DECIMAL DEFAULT 0,
  category VARCHAR,                     -- 'A', 'B', 'C'
  school_type VARCHAR,                  -- 'Boys', 'Girls', 'Mixed'
  updated_at TIMESTAMP DEFAULT NOW()
);
