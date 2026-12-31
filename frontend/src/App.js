import React, { useState, useEffect } from 'react';
import { BrowserRouter, Routes, Route, Link, useNavigate, useParams } from 'react-router-dom';
import { Login, Home, VideoPlayer, Dashboard } from './components';

const API_BASE = 'http://localhost:3000/api/v2';

function App() {
  return (
    <BrowserRouter>
      <div className="app">
        <nav className="navbar">
          <Link to="/" className="logo">Movie<span className="text-accent">Box</span> Pro</Link>
          <div className="nav-links">
            <Link to="/">Home</Link>
            <Link to="/login">Login</Link>
            <Link to="/dashboard">Dashboard</Link>
          </div>
        </nav>

        <main className="main">
          <Routes>
            <Route path="/" element={<Home />} />
            <Route path="/login" element={<Login />} />
            <Route path="/video/:id" element={<VideoPlayer />} />
            <Route path="/dashboard" element={<Dashboard />} />
          </Routes>
        </main>

        <footer className="footer">
          MovieBox Pro v26.1225.20 &nbsp;|&nbsp; Reverse-engineered architecture from APK 26.1225.20
        </footer>
      </div>
    </BrowserRouter>
  );
}

export default App;
