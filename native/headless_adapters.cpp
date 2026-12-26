// SPDX-License-Identifier: GPL-2.0-or-later
// Headless test adapters: only display/audio/config are replaced, simulation is unchanged.
#include "lincity-ng/Config.hpp"
#include "lincity-ng/Mps.hpp"
#include "lincity-ng/Sound.hpp"
template<typename T> Config::Option<T>::Option() = default;
template<typename T> Config::Option<T>::Option(const T& v) : default_(v) { }
template<typename T> const T& Config::Option<T>::get() const { if(session)return *session;if(config)return *config;return *default_; }
template class Config::Option<bool>;
template class Config::Option<int>;
template class Config::Option<std::string>;
template class Config::Option<std::filesystem::path>;
int simDelay=100;
Config::Config() { carsEnabled.default_=false; }
Config::~Config()=default;
Config* getConfig() { static Config config;return &config; }
Sound* getSound() { return nullptr; }
void Sound::playASound(MIX_Audio*) { }
// Format inventory and production with the same helpers as the desktop UI.
// Adapted from LinCity-NG Mps.cpp, David Kamphausen and David Bears.
#include <sstream>
#include <iomanip>
Mps::Mps() = default;
Mps::~Mps() = default;
void Mps::addText(const std::string& s) { lines.push_back(s); }
void Mps::addBlank() { lines.emplace_back(); }
bool Mps::isFull() const { return lines.size()>=PARAGRAPH_COUNT; }
void Mps::fillBlank() { while (!isFull()) addBlank(); }
void Mps::reset() { lines.clear(); }
void Mps::clear() { lines.clear(); }
#ifndef _
#define _(s) (s)
#endif
void
Mps::add_s(const std::string &t) {
  addText(_(t.c_str()));
}

void
Mps::add_fp(int i, double f) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << f << "%"
  ).str());
}

void
Mps::add_f(double f) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << f
  ).str());
}

void
Mps::add_sf(const std::string& s, double fl) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s.c_str()) << "\t" << fl
  ).str());
}


void
Mps::add_d(int d) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << d
  ).str());
}

void
Mps::add_ss(const std::string& s1, const std::string& s2) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s1.c_str()) << "\t" << _(s2.c_str())
  ).str());
}

void
Mps::add_sd(const std::string& s, int d) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s.c_str()) << "\t" << d
  ).str());
}

void
Mps::add_ssd(const std::string& s1, const std::string& s2, int d) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s1.c_str()) << "\t" << _(s2.c_str()) << "\t" << d
  ).str());
}

void
Mps::add_sfp(const std::string& s, double fl) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s.c_str()) << "\t" << fl << "%"
  ).str());
}

void
Mps::add_sdd(const std::string& s, int d1, int d2) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s.c_str()) << "\t" << d1 << "\t" << d2
  ).str());
}

void
Mps::add_sddp(const std::string& s, int d, int max) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << _(s.c_str()) << "\t" << d << "\t" << (max ? d*100.0/max : 0.0) << "%"
  ).str());
}

void
Mps::add_tsddp(const std::string& t1, const std::string& s2, int d, int max) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << t1 << _(s2.c_str()) << "\t" << d << "\t"
    << (max ? d*100.0/max : 0.0) << "%"
  ).str());
}

void
Mps::add_ttt(const std::string& t1, const std::string& t2, const std::string& t3
) {
  addText((std::ostringstream() << std::setprecision(1) << std::fixed
    << t1 << "\t" << t2 << "\t" << t3
  ).str());
}


