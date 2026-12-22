import Foundation

// Android res/values*/cinema_strings.xml (0791f93): every text of the Cinema's screens, in the menu's language. The
// films' own texts (names, narration, questions, feelings, feedback, closing) are in each film's film.json, in Hebrew
// and English only (CinemaFilms.contentLanguages). The catalogue keys are identifiers ("cinema.watchAgain").

struct CinemaCopy {
    let locale: InterfaceLocaleID

    /// The game's title, on its sign.
    var title: String { locale.text("cinema.title") }
    /// The menu card's label (two lines, as on Android: "Minik's\nCinema").
    var menu: String { locale.text("cinema.menu") }
    /// Under the title on the film selection; said by the speaker button there.
    var chooseFilm: String { locale.text("cinema.chooseFilm") }
    var watchAgain: String { locale.text("cinema.watchAgain") }
    /// VoiceOver: the film while it plays (a tap pauses it).
    var pauseFilm: String { locale.text("cinema.pause") }
    /// VoiceOver: the paused film (a tap goes on from the same moment).
    var continueFilm: String { locale.text("cinema.continue") }
    /// The ordering activity's heading, read aloud when it appears.
    var putInOrder: String { locale.text("cinema.putInOrder") }
    var playAgain: String { locale.text("cinema.playAgain") }
    var anotherFilm: String { locale.text("cinema.anotherFilm") }
    /// The success screen's heading (not spoken).
    var wellDone: String { locale.text("cinema.wellDone") }
    /// VoiceOver: the speaker button.
    var hear: String { locale.text("cinema.hear") }
    /// VoiceOver: a story picture.
    var storyPicture: String { locale.text("cinema.storyPicture") }
    /// VoiceOver: added to a poster's name once the film is finished.
    var goldStar: String { locale.text("cinema.goldStar") }
    var close: String { locale.text("Close") }

    /// VoiceOver: an empty numbered place.
    func place(_ number: Int) -> String { locale.text("cinema.place \(number)") }
}
